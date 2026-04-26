# frozen_string_literal: true

VisualModels.configure do |config|
  config.title = 'Blog Example – Model Graph'
  config.include_active_model = true

  config.scopes = {
    'all'     => nil,
    'core'    => %w[User Admin Post Comment Tag PostTag Image ContactForm],
    'billing' => /^Billing::/
  }
end
