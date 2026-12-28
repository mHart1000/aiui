Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"

  namespace :api do
    devise_for :users, path: "", path_names: {
      sign_in: "login",
      sign_out: "logout",
      registration: "signup"
    }, controllers: {
      sessions: "api/sessions",
      registrations: "api/registrations"
    }

    resources :conversations, only: [ :index, :create, :show, :update, :destroy ] do
      collection { get :search }
      member do
        post :fork, action: :create_fork
        post :duplicate
        patch :web_search_settings
      end
      resources :messages, only: [ :update, :destroy ]
      post "messages/stream", to: "messages#create_streaming"
    end
    resources :models, only: [ :index ] do
      get :llama_context, on: :collection
    end
    resources :rag_documents, only: [ :index, :create, :destroy ]
    resources :projects, only: [ :index, :create, :update, :destroy ]
    resources :skills, only: [ :index, :create, :update, :destroy ]

    get "user", to: "user#show"
    patch "user", to: "user#update"

    resource :tts, only: [], controller: "tts" do
      post :synthesize
      get :voices
      get :status
      post :warmup
    end
    post "tts/stream", to: "tts_stream#stream"
    post "voice_chat", to: "voice_chat#stream"

    resource :stt, only: [], controller: "stt" do
      post :transcribe
    end
  end
end
