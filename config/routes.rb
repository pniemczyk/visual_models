# frozen_string_literal: true

VisualModels::Engine.routes.draw do
  root to: 'graph#index'
  get 'graph.json', to: 'graph#show', as: :graph_json
  get 'source',     to: 'graph#source', as: :source
end
