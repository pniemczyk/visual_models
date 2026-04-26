# frozen_string_literal: true

require_relative 'lib/visual_models/version'

Gem::Specification.new do |spec|
  spec.name        = 'visual_models'
  spec.version     = VisualModels::VERSION
  spec.authors     = ['Pawel Niemczyk']
  spec.email       = ['pniemczyk.info@gmail.com']
  spec.license     = 'MIT'

  spec.summary     = 'Interactive ActiveRecord / ActiveModel association graph for Rails — development only.'
  spec.description = <<~DESC
    visual_models mounts a self-contained D3-powered association graph at any path in your
    Rails app. It introspects ApplicationRecord (and, optionally, ActiveModel-only
    classes) at runtime, walks every reflection (belongs_to, has_one, has_many,
    has_many :through, has_and_belongs_to_many, polymorphic), and renders an
    interactive force-directed graph with search, zoom, drag-to-rearrange, position
    persistence, and a click-through details panel.

    Ships with zero asset-pipeline dependencies — D3 and Stimulus are loaded from CDN.
    Recommended for development environments only.
  DESC

  spec.homepage              = 'https://github.com/pniemczyk/visual_models'
  spec.required_ruby_version = '>= 3.1'

  spec.metadata = {
    'homepage_uri'          => 'https://github.com/pniemczyk/visual_models',
    'source_code_uri'       => 'https://github.com/pniemczyk/visual_models',
    'documentation_uri'     => 'https://pniemczyk.github.io/visual_models/',
    'changelog_uri'         => 'https://github.com/pniemczyk/visual_models/blob/main/CHANGELOG.md',
    'rubygems_mfa_required' => 'true'
  }

  # Only ship the engine source — docs/ and example/ are intentionally excluded.
  spec.files = Dir['{app,config,lib}/**/*', 'LICENSE', 'README.md']
  spec.require_paths = ['lib']

  spec.add_dependency 'rails', '>= 7.0', '< 9'
end
