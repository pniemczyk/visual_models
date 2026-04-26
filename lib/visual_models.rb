# frozen_string_literal: true

require 'visual_models/version'
require 'visual_models/config'
require 'visual_models/installer'
require 'visual_models/engine'

module VisualModels
  class << self
    def configure
      yield config
    end

    def config
      @config ||= Config.new
    end

    def reset_config!
      @config = Config.new
    end
  end
end
