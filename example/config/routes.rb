# frozen_string_literal: true

Rails.application.routes.draw do
  root to: redirect('/dev/models')

  mount VisualModels::Engine, at: '/dev/models'
end
