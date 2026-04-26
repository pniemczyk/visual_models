# frozen_string_literal: true

module VisualModels
  class ApplicationController < ActionController::Base
    protect_from_forgery with: :exception

    before_action :authenticate!

    private

    def authenticate!
      return if VisualModels.config.username.blank?

      authenticate_or_request_with_http_basic('VISUAL_MODELS') do |u, p|
        ActiveSupport::SecurityUtils.secure_compare(u.to_s, VisualModels.config.username.to_s) &&
          ActiveSupport::SecurityUtils.secure_compare(p.to_s, VisualModels.config.password.to_s)
      end
    end
  end
end
