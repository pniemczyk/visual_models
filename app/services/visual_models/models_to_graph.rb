# frozen_string_literal: true

# Introspects ActiveRecord (and optionally ActiveModel) classes and produces a
# graph payload consumable by the D3 force-directed renderer.
#
# Returns:
#   {
#     nodes: [
#       {
#         id:           'User',
#         table:        'users',
#         database:     'primary' | 'analytics' | nil,   # multi-DB awareness
#         is_view:      false,                            # backed by a DB view?
#         kind:         'active_record' | 'active_model' | 'sti_child' | 'abstract',
#         sti_parent:   'Person' | nil,
#         abstract:     false,
#         module:       'Admin' | nil,
#         fields:       [{ name:, type:, primary:, fk: }],
#         virtuals:     [{ name:, type: }],
#         validations:  [{ attribute:, kind:, options: }],
#         counts:       { fields:, virtuals:, associations: }
#       }, …
#     ],
#     links: [
#       {
#         from:        'Comment',
#         to:          'Post',
#         name:        'post',
#         macro:       'belongs_to' | 'has_one' | 'has_many' | 'has_and_belongs_to_many',
#         through:     'tags' | nil,
#         polymorphic: false,
#         optional:    false,
#         inverse:     'comments' | nil,
#         class_name:  'Post'
#       }, …
#     ],
#     polymorphic_targets: [
#       {
#         id:         '<polymorphic:imageable>',
#         name:       'imageable',
#         users:      [{ model: 'Image', association: 'imageable' }],
#         candidates: [{ model: 'Post', association: 'images', macro: 'has_many' }, …]
#       }, …
#     ],
#     sti_links: [{ from: 'Admin', to: 'User' }],
#     databases: ['primary', 'analytics']
#   }
module VisualModels
  class ModelsToGraph
    POLY_NODE_PREFIX = '<polymorphic:'

    def self.call(scope: nil)
      new(scope: scope).call
    end

    def initialize(scope: nil)
      @scope_label = scope&.to_s
      @nodes       = []
      @links       = []
      @poly_nodes  = {}
      @sti_links   = []
      @views_cache = {}
    end

    def call
      eager_load!
      models = scoped_models

      models.each { |m| @nodes << build_node(m) }
      models.each { |m| collect_links_for(m, models) }
      collect_polymorphic_candidates(models)
      collect_sti_for(models)

      {
        nodes:                @nodes,
        links:                @links,
        polymorphic_targets:  @poly_nodes.values,
        sti_links:            @sti_links,
        databases:            @nodes.map { |n| n[:database] }.compact.uniq.sort
      }
    end

    private

    # ── model discovery ───────────────────────────────────────────────────

    # Force-load app/ so descendants is populated. Safe (and a no-op) if the
    # host app has eager loading enabled in this env.
    def eager_load!
      Rails.application.eager_load! if Rails.application
    rescue StandardError => e
      Rails.logger&.warn("[visual_models] eager_load! failed: #{e.message}")
    end

    # Resolves VisualModels.config.base_class into an array of concrete base classes.
    # nil/empty means "every AR hierarchy" — walk ActiveRecord::Base.descendants
    # directly so AuditRecord / AnalyticsRecord / any other abstract base set up
    # via `connects_to` is picked up automatically.
    def configured_bases
      cfg = VisualModels.config.base_class
      list = case cfg
             when nil   then []
             when Array then cfg
             else            [cfg]
             end
      list.map { |x| x.is_a?(Class) ? x : x.to_s.safe_constantize }.compact
    end

    def all_active_record_models
      bases = configured_bases

      collected =
        if bases.empty?
          ar_root = 'ActiveRecord::Base'.safe_constantize
          ar_root ? ar_root.descendants : []
        else
          bases.flat_map(&:descendants)
        end

      collected.uniq.reject { |k| k.name.nil? }
    end

    def all_active_model_models
      return [] unless VisualModels.config.include_active_model

      ObjectSpace.each_object(Class).select do |k|
        next false if k.name.nil?
        next false if active_record_class?(k)
        next false unless includes_active_model?(k)
        next false if k.name.start_with?('ActiveModel::', 'ActiveRecord::', 'ActionController::')

        true
      end
    end

    def active_record_class?(klass)
      defined?(ActiveRecord::Base) && klass < ActiveRecord::Base
    rescue StandardError
      false
    end

    def includes_active_model?(klass)
      (defined?(ActiveModel::Model)      && klass.include?(ActiveModel::Model))      ||
        (defined?(ActiveModel::Attributes) && klass.include?(ActiveModel::Attributes))
    rescue StandardError
      false
    end

    def scoped_models
      base = (all_active_record_models + all_active_model_models).uniq.sort_by(&:name)
      base = base.reject { |k| excluded?(k.name) }
      apply_scope(base)
    end

    def excluded?(name)
      VisualModels.config.exclude.any? do |pattern|
        case pattern
        when Regexp then pattern.match?(name)
        else             pattern.to_s == name
        end
      end
    end

    def apply_scope(models)
      filter = VisualModels.config.scopes[@scope_label] || VisualModels.config.scopes[VisualModels.config.scopes.keys.first]
      return models if filter.nil?

      case filter
      when Regexp
        models.select { |k| filter.match?(k.name) }
      when Proc
        Array(filter.call).map { |x| x.is_a?(Class) ? x : x.to_s.safe_constantize }.compact
      when Array
        wanted = filter.map { |x| x.is_a?(Class) ? x.name : x.to_s }.to_set
        models.select { |k| wanted.include?(k.name) }
      else
        models
      end
    end

    # ── nodes ─────────────────────────────────────────────────────────────

    def build_node(model)
      ar     = active_record_class?(model)
      sti    = ar && sti_parent(model)
      kind   = if !ar
                 'active_model'
               elsif model.abstract_class?
                 'abstract'
               elsif sti
                 'sti_child'
               else
                 'active_record'
               end

      fields    = ar ? db_fields_for(model) : []
      virtuals  = virtual_fields_for(model, ar)
      validates = validations_for(model)
      assoc_n   = ar ? safe_associations(model).size : 0

      {
        id:              model.name,
        table:           (ar && !model.abstract_class? ? safe_table_name(model) : nil),
        database:        database_for(model),
        is_view:         view_backed?(model),
        kind:            kind,
        sti_parent:      (sti ? sti.name : nil),
        abstract:        ar && model.abstract_class?,
        module:          module_namespace(model),
        fields:          fields,
        virtuals:        virtuals,
        validations:     validates,
        source_location: source_location_for(model),
        counts:          { fields: fields.size, virtuals: virtuals.size, associations: assoc_n }
      }
    end

    def safe_table_name(model)
      model.table_name
    rescue StandardError
      nil
    end

    def db_fields_for(model)
      pk = safe_primary_key(model)
      fk_cols = foreign_key_columns(model)
      cols = safe_columns(model)
      cols.map do |c|
        {
          name:    c.name,
          type:    c.type.to_s,
          primary: c.name == pk,
          fk:      fk_cols.include?(c.name)
        }
      end
    end

    def safe_primary_key(model)
      model.primary_key
    rescue StandardError
      'id'
    end

    def safe_columns(model)
      model.columns
    rescue StandardError
      []
    end

    def foreign_key_columns(model)
      cols = Set.new
      safe_associations(model).each do |a|
        next unless a.macro == :belongs_to

        cols << a.foreign_key.to_s
        cols << a.foreign_type.to_s if a.polymorphic?
      end
      cols
    end

    # Virtual ActiveModel attributes that are NOT backed by a DB column.
    def virtual_fields_for(model, is_ar)
      types = safe_attribute_types(model)
      return [] if types.empty?

      column_names = is_ar ? safe_columns(model).map(&:name).to_set : Set.new
      types.reject { |name, _| column_names.include?(name.to_s) }.map do |name, type|
        { name: name.to_s, type: short_type_name(type) }
      end
    end

    def safe_attribute_types(model)
      return {} unless model.respond_to?(:attribute_types)

      model.attribute_types
    rescue StandardError
      {}
    end

    def short_type_name(type)
      cls = type.respond_to?(:type) ? type.type.to_s : type.class.name.to_s
      cls.split('::').last.to_s.sub(/^Type$/, '').underscore.presence || cls
    end

    def validations_for(model)
      return [] unless model.respond_to?(:validators)

      model.validators.flat_map do |v|
        kind = v.kind.to_s
        opts = v.options.dup
        opts.delete(:if)
        opts.delete(:unless)
        v.attributes.map { |attr| { attribute: attr.to_s, kind: kind, options: opts } }
      end
    rescue StandardError
      []
    end

    def module_namespace(model)
      parts = model.name.split('::')
      parts.length > 1 ? parts[0..-2].join('::') : nil
    end

    def source_location_for(model)
      file, line = Object.const_source_location(model.name)
      return nil unless file

      abs = Pathname.new(file)
      return nil unless abs.exist?

      relative = abs.relative_path_from(Rails.root).to_s
      { file: relative, line: (line || 1) }
    rescue StandardError
      nil
    end

    # ── multi-database / DB views ─────────────────────────────────────────

    # Returns the `database.yml` connection key for this model, e.g. 'primary'
    # or 'analytics'. Falls back to the database name from the underlying
    # config when the connection is unnamed. nil for abstract / non-AR models.
    def database_for(model)
      return nil unless active_record_class?(model)
      return nil if model.abstract_class?

      cfg = (model.connection_db_config if model.respond_to?(:connection_db_config))
      return nil unless cfg

      name = cfg.respond_to?(:name) ? cfg.name.to_s : nil
      return name if name && !name.empty?

      cfg.respond_to?(:database) ? cfg.database.to_s : nil
    rescue StandardError
      nil
    end

    # True when the model is backed by a database VIEW (rather than a table).
    # Uses `connection.views`, which all major adapters implement.
    def view_backed?(model)
      return false unless active_record_class?(model)
      return false if model.abstract_class?

      table = safe_table_name(model)
      return false unless table

      views_for(model).include?(table)
    rescue StandardError
      false
    end

    def views_for(model)
      conn = model.connection
      return [] unless conn.respond_to?(:views)

      @views_cache[conn.object_id] ||= (conn.views || [])
    rescue StandardError
      []
    end

    # ── associations ──────────────────────────────────────────────────────

    def safe_associations(model)
      model.reflect_on_all_associations
    rescue StandardError
      []
    end

    def collect_links_for(model, all_models)
      known_names = all_models.map(&:name).to_set

      safe_associations(model).each do |a|
        if a.polymorphic?
          poly_id = "#{POLY_NODE_PREFIX}#{a.name}>"
          @poly_nodes[poly_id] ||= {
            id:         poly_id,
            name:       a.name.to_s,
            users:      [],
            candidates: []
          }
          @poly_nodes[poly_id][:users] << { model: model.name, association: a.name.to_s }
          @links << link_payload(model.name, poly_id, a, polymorphic: true)
          next
        end

        target_name = resolve_target_name(a)
        next unless target_name && known_names.include?(target_name)

        @links << link_payload(model.name, target_name, a)
      end
    end

    # For each polymorphic interface (e.g. `:imageable`), find every model
    # that exposes the *other side* via `as: :imageable` — these are the
    # candidate concrete classes the polymorphic_type column may point at.
    def collect_polymorphic_candidates(models)
      @poly_nodes.each_value do |node|
        sym = node[:name].to_sym

        models.each do |m|
          next unless active_record_class?(m)

          safe_associations(m).each do |a|
            next if a.macro == :belongs_to
            next unless a.options[:as] == sym

            node[:candidates] << {
              model:       m.name,
              association: a.name.to_s,
              macro:       a.macro.to_s
            }
          end
        end

        node[:candidates].uniq! { |c| [c[:model], c[:association]] }
        node[:users].uniq!      { |u| [u[:model], u[:association]] }
      end
    end

    def resolve_target_name(reflection)
      reflection.klass.name
    rescue StandardError
      reflection.options[:class_name]&.to_s ||
        reflection.name.to_s.classify
    end

    def link_payload(from, to, reflection, polymorphic: false)
      {
        from:        from,
        to:          to,
        name:        reflection.name.to_s,
        macro:       reflection.macro.to_s,
        through:     reflection.options[:through]&.to_s,
        polymorphic: polymorphic,
        optional:    reflection.options[:optional] == true,
        inverse:     safe_inverse(reflection),
        class_name:  reflection.options[:class_name]&.to_s
      }
    end

    def safe_inverse(reflection)
      reflection.inverse_of&.name&.to_s
    rescue StandardError
      nil
    end

    # ── STI ───────────────────────────────────────────────────────────────

    # An STI parent is a *concrete* AR class that another model inherits from.
    # Abstract bases (ApplicationRecord, AuditRecord, …) and ActiveRecord::Base
    # itself are excluded — they're the regular class hierarchy, not STI.
    def sti_parent(model)
      return nil unless active_record_class?(model)

      sc = model.superclass
      return nil unless sc.is_a?(Class) && active_record_class?(sc)
      return nil if sc.abstract_class?

      ar_root = 'ActiveRecord::Base'.safe_constantize
      return nil if ar_root && sc == ar_root

      sc
    end

    def collect_sti_for(models)
      names = models.map(&:name).to_set
      models.each do |m|
        parent = sti_parent(m)
        next unless parent
        next unless names.include?(parent.name)

        @sti_links << { from: parent.name, to: m.name }
      end
    end
  end
end
