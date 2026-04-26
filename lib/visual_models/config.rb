# frozen_string_literal: true

module VisualModels
  # Configuration for the visual_models engine.
  #
  # @example Minimal setup (no auth, all ApplicationRecord descendants)
  #   VisualModels.configure do |c|
  #     # no-op — just mounting the engine is enough
  #   end
  #
  # @example With basic auth, ActiveModel inclusion, and named scopes
  #   VisualModels.configure do |c|
  #     c.username = 'admin'
  #     c.password = 'secret'
  #
  #     c.include_active_model = true
  #
  #     c.exclude = [/^Audit::/, 'LegacyImport']
  #
  #     c.scopes = {
  #       'all'       => nil,
  #       'core'      => -> { [User, Post, Comment, Tag] },
  #       'admin'     => /^Admin::/
  #     }
  #   end
  #
  # @example Multi-database app — explicit bases
  #   # Equivalent to the default (nil), but explicit if you prefer:
  #   VisualModels.configure do |c|
  #     c.base_class = ['ApplicationRecord', 'AuditRecord', 'AnalyticsRecord']
  #   end
  class Config
    # HTTP Basic Auth credentials. Leave nil to disable auth entirely.
    attr_accessor :username, :password

    # Page title shown in the browser tab and header.
    attr_accessor :title

    # Abstract base(s) whose descendants are introspected.
    #
    # Accepts:
    #   - nil      — auto-discover. Walks `ActiveRecord::Base.descendants`, which
    #                catches ApplicationRecord, AuditRecord, AnalyticsRecord, and any
    #                other abstract base your app defines. Recommended default.
    #   - String   — single class name, e.g. 'ApplicationRecord'.
    #   - Array    — list of class names, e.g. ['ApplicationRecord', 'AuditRecord'].
    attr_accessor :base_class

    # Whether to also pull in ActiveModel-only classes (those that include
    # ActiveModel::Model or ActiveModel::Attributes) — handy for form objects.
    attr_accessor :include_active_model

    # Array of class-name strings or Regexp patterns. Any model whose name matches
    # is dropped from the graph.
    attr_accessor :exclude

    # Hash of label => filter. Each entry becomes a tab.
    #
    # Filter values:
    #   - nil       — all classes (after `exclude` is applied)
    #   - Regexp    — keep models whose name matches
    #   - Proc      — invoked at request time, must return an array of classes
    #   - Array     — explicit list of class names (strings) or class objects
    attr_accessor :scopes

    def initialize
      @username             = nil
      @password             = nil
      @title                = 'Model Graph'
      @base_class           = nil   # auto-discover every AR hierarchy
      @include_active_model = false
      @exclude              = []
      @scopes               = { 'all' => nil }
    end
  end
end
