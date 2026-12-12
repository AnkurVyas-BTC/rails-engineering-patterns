# frozen_string_literal: true

Rails.application.routes.draw do
  resources :loans, only: :create
  resources :books, only: :index do
    get :popular, on: :collection
  end
end
