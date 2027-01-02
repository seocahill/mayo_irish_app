Rails.application.routes.draw do
  use_doorkeeper do
    controllers authorizations: "oauth/authorizations", tokens: "oauth/tokens"
  end

  # claude.ai MCP connector: OAuth 2.1 discovery, dynamic client registration,
  # and the MCP endpoint itself.
  get ".well-known/oauth-authorization-server", to: "oauth/metadata#authorization_server"
  get ".well-known/oauth-authorization-server/mcp", to: "oauth/metadata#authorization_server"
  get ".well-known/oauth-protected-resource", to: "oauth/metadata#protected_resource", as: :oauth_protected_resource
  get ".well-known/oauth-protected-resource/mcp", to: "oauth/metadata#protected_resource"
  post "oauth/register", to: "oauth/registrations#create", as: :oauth_register
  match "mcp", to: "mcp#invoke", via: %i[get post], as: :mcp

  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]
  get "pending", to: "registrations#pending", as: :pending_approval
  resources :passwords, param: :token, only: %i[new create edit update]

  root "home#show"
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "offline" => "offlines#show", as: :offline
  resource :guide, only: :show
  resource :whats_new, only: %i[show update], controller: "whats_new"
  resource :onboarding, only: %i[new create]
  resource :daily_time, only: :update
  resources :devices, only: %i[index destroy] do
    delete :others, on: :collection, action: :destroy_others
  end
  get "search", to: "search#index", as: :search
  resources :vocabulary_items, only: [] do
    resource :pronunciation, only: :show
    resources :recording_suggestions, only: :index, controller: "vocabulary_item_recording_suggestions"
    resources :listening_clips, only: :index, controller: "vocabulary_item_listening_clips"
  end
  resources :recording_suggestions, only: :update
  resources :listening_clips, only: %i[show update] do
    resource :listen, only: :create
    resource :dictation, only: :create
    resource :listening_time, only: :update, controller: "clip_listening_times"
  end
  resources :listens, only: :index
  resource :speaking_time, only: :create
  resource :weeks, only: :show
  resource :words, only: :show
  resource :phrases, only: :show
  resource :grammar, only: :show, controller: "grammar"
  resource :speaking, only: :show, controller: "speaking"
  resources :recordings, only: :show do
    resource :listening_time, only: :update
    resource :follow, only: :update, controller: "recording_follows"
    resources :questions, only: :create, controller: "recording_questions"
  end
  resources :recording_questions, only: :destroy
  resources :grammar_rules, only: [] do
    resources :phrases, only: :create, controller: "grammar_rule_phrases"
  end
  resources :exercises, only: [] do
    resource :attempt, only: :create, controller: "exercise_attempts"
  end
  resources :chat_messages, only: [] do
    resource :pronunciation, only: :show, controller: "chat_message_pronunciations"
    resource :flag, only: :create, controller: "chat_message_flags"
  end
  resources :flagged_replies, only: %i[index destroy]
  resources :invitations, only: %i[create destroy]
  resources :dialect_substitutions, except: :show
  resource :vocabulary_gaps, only: :show
  resources :vocabulary_items, only: [] do
    resource :part_of_speech, only: :update, controller: "vocabulary_item_parts_of_speech"
    resources :form_suggestions, only: :index, controller: "vocabulary_item_form_suggestions"
    resource :form_acceptance, only: :create, controller: "vocabulary_item_form_acceptances"
    resource :form_dismissal, only: :create, controller: "vocabulary_item_form_dismissals"
  end
  resource :course_tools, only: :show
  resource :where_taught, only: :show, controller: "where_taught"
  resource :abairt_usage, only: :show, controller: "abairt_usage"
  resource :hard_words, only: :show
  resource :hard_phrases, only: :show
  resource :hard_exercises, only: :show
  resource :hard_genders, only: :show
  resource :hard_noun_forms, only: :show
  resource :hard_clips, only: :show
  resource :hard_recordings, only: :show
  resource :repeated_words, only: :show
  resources :learner_questions, only: :index do
    resource :idea, only: :create, controller: "learner_question_ideas"
  end
  resources :course_proposals, only: %i[index create update] do
    resources :comments, only: :create, controller: "proposal_comments"
  end
  resource :usage, only: :show, controller: "usage"
  resources :learners, only: %i[index show] do
    resource :approval, only: :create, controller: "learner_approvals"
    resource :editor_role, only: %i[create destroy], controller: "learner_editor_roles"
  end
  resources :native_questions, only: %i[index create]
  resources :course_questions, path: "ask", only: %i[new create]
  resource :speech, only: :show
  resources :lessons, only: [:index, :new, :create, :show, :edit, :update] do
    resource :review, only: %i[create destroy], controller: "lesson_reviews"
    resources :slots, only: %i[create destroy], controller: "lesson_slots", shallow: true
    resources :recording_suggestions, only: :index, controller: "lesson_recording_suggestions"
    resource :recording_approval, only: :create, controller: "lesson_recording_approvals"
    resources :listening_clips, only: :index, controller: "lesson_listening_clips"
    resources :versions, only: :index do
      resource :undo, only: :create, controller: "version_undos"
    end
    resources :grammar_rules, only: [:edit, :update], shallow: true
    resources :grammar_sections, only: [:edit, :update], shallow: true
    resources :exercises, only: [:edit, :update], shallow: true
    resources :lesson_blocks, only: [:create, :edit, :update, :destroy], shallow: true do
      resource :listening_time, only: :update, controller: "lesson_block_listening_times"
      post :reorder, on: :collection
    end
    resource :chat, only: [:show], controller: "lesson_chat" do
      post :message,  on: :member
      delete :clear,  on: :member
    end
    resource :conversation, only: %i[show destroy], controller: "lesson_conversations" do
      resources :messages, only: :create, controller: "lesson_conversation_messages"
    end
    resource :quiz, only: [:show], controller: "quizzes" do
      post   :answer, on: :member
      delete :reset,  on: :member
    end
  end
  resource :review, only: [:show] do
    post   :answer, on: :member
    delete :reset,  on: :member
  end
  get "up" => "health#show", as: :rails_health_check
  post "csp-reports" => "csp_reports#create", as: :csp_reports
end
