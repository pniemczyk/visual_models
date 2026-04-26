# frozen_string_literal: true

require 'rails/engine'

module VisualModels
  class Engine < ::Rails::Engine
    isolate_namespace VisualModels

    initializer 'visual_models.autoload', before: :set_autoload_paths do |app|
      app.config.autoload_paths << root.join('app', 'services')
    end

    rake_tasks do
      load File.expand_path('../tasks/visual_models_tasks.rake', __dir__)
    end
  end
end
