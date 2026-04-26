# frozen_string_literal: true

namespace :visual_models do
  desc 'Install visual_models: mount the engine in routes.rb and create config/initializers/visual_models.rb'
  task :install do
    installer = VisualModels::Installer.new(Rails.root)
    installer.run
  end
end
