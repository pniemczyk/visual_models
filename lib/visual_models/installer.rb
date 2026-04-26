# frozen_string_literal: true

module VisualModels
  # Handles the `rails visual_models:install` setup steps.
  # Keeps rake task logic out of the .rake file so it is testable.
  class Installer
    MOUNT_SNIPPET = <<~RUBY
      \n  # visual_models — interactive ActiveRecord association graph (development only)
        mount VisualModels::Engine, at: '/dev/models' if Rails.env.development?
    RUBY

    INITIALIZER_CONTENT = <<~RUBY
      # frozen_string_literal: true

      # visual_models — interactive ActiveRecord / ActiveModel association graph
      # Mount point is configured in config/routes.rb.
      # Remove this file and the mount if you no longer need the graph.
      #
      # Docs: https://github.com/pniemczyk/visual_models
      return unless Rails.env.development?

      VisualModels.configure do |c|
        # HTTP Basic Auth — leave username nil to disable.
        # c.username = ENV.fetch('VMODEL_USER', nil)
        # c.password = ENV.fetch('VMODEL_PASS', nil)

        # Abstract base(s) whose descendants are introspected.
        # Default (nil) auto-discovers every AR hierarchy by walking
        # ActiveRecord::Base.descendants — picks up ApplicationRecord,
        # AuditRecord, AnalyticsRecord, etc. without further configuration.
        # Override only if you want to restrict the graph:
        # c.base_class = 'ApplicationRecord'
        # c.base_class = ['ApplicationRecord', 'AuditRecord']

        # Include ActiveModel-only classes (form objects, etc.) too.
        # c.include_active_model = false

        # Drop classes by name or regexp.
        # c.exclude = [/^Audit::/, 'LegacyImport']

        # Tabs — each entry is a filter applied on top of the base set.
        # nil = no filter, Regexp = name match, Proc = explicit list, Array = names/classes.
        # c.scopes = {
        #   'all'   => nil,
        #   'core'  => /^(User|Post|Comment|Tag)$/,
        #   'admin' => /^Admin::/
        # }

        # Title shown in the browser tab and page header.
        # c.title = 'Model Graph'
      end
    RUBY

    def initialize(app_root)
      @root = Pathname.new(app_root)
    end

    def run
      mount_engine
      create_initializer
      print_summary
    end

    private

    # ── routes.rb ────────────────────────────────────────────────────────

    def mount_engine
      routes_file = @root.join('config', 'routes.rb')

      unless routes_file.exist?
        warn_line 'config/routes.rb not found — skipping route mount.'
        return
      end

      content = routes_file.read

      if content.include?('VisualModels::Engine')
        skip_line 'config/routes.rb already contains VisualModels::Engine mount — skipping.'
        return
      end

      # Insert the mount just before the closing `end` of the draw block.
      updated = content.sub(/^end\s*\z/, "#{MOUNT_SNIPPET}end\n")

      if updated == content
        warn_line 'Could not find a suitable insertion point in config/routes.rb.'
        warn_line "Add this manually inside your routes.draw block:\n"
        warn_line "  mount VisualModels::Engine, at: '/dev/models' if Rails.env.development?\n"
        return
      end

      routes_file.write(updated)
      ok_line 'Mounted VisualModels::Engine at /dev/models in config/routes.rb'
    end

    # ── initializer ───────────────────────────────────────────────────────

    def create_initializer
      initializer_file = @root.join('config', 'initializers', 'visual_models.rb')

      if initializer_file.exist?
        skip_line 'config/initializers/visual_models.rb already exists — skipping.'
        return
      end

      initializer_file.write(INITIALIZER_CONTENT)
      ok_line 'Created config/initializers/visual_models.rb'
    end

    # ── summary ───────────────────────────────────────────────────────────

    def print_summary
      puts
      puts cyan('  visual_models installed successfully!')
      puts
      puts '  Visit the model graph at:'
      puts cyan('    http://localhost:3000/dev/models')
      puts
      puts '  To customise (auth, scopes, exclusions, title) edit:'
      puts cyan('    config/initializers/visual_models.rb')
      puts
      puts '  Security reminder:'
      puts yellow('    The engine is guarded by `if Rails.env.development?`.')
      puts yellow('    Do not remove that guard or mount it in production without auth.')
      puts
    end

    # ── output helpers ────────────────────────────────────────────────────

    def ok_line(msg)
      puts "  #{green('✓')}  #{msg}"
    end

    def skip_line(msg)
      puts "  #{yellow('-')}  #{msg}"
    end

    def warn_line(msg)
      puts "  #{yellow('!')}  #{msg}"
    end

    def green(str)  = colorize(str, 32)
    def yellow(str) = colorize(str, 33)
    def cyan(str)   = colorize(str, 36)

    def colorize(str, code)
      $stdout.isatty ? "\e[#{code}m#{str}\e[0m" : str
    end
  end
end
