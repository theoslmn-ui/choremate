Rails.application.routes.draw do
  # Home: my household's chores, most urgent first.
  get("/", { :controller => "chores", :action => "index" })

  #------------------------------
  # Chores

  get("/chores", { :controller => "chores", :action => "index" })

  # The add and edit forms. "/chores/new" must come before "/chores/:path_id",
  # or Rails would think "new" is a chore's id.
  get("/chores/new", { :controller => "chores", :action => "new" })
  post("/insert_chore", { :controller => "chores", :action => "create" })

  get("/chores/:path_id", { :controller => "chores", :action => "show" })

  get("/chores/:path_id/edit", { :controller => "chores", :action => "edit" })
  post("/modify_chore/:path_id", { :controller => "chores", :action => "update" })

  post("/delete_chore/:path_id", { :controller => "chores", :action => "destroy" })

  # Mark a chore done: records who did it and passes the turn on.
  post("/complete_chore/:path_id", { :controller => "chores", :action => "complete" })

  # Flag a chore so whoever's turn it is knows it needs doing now; again to remove the flag.
  post("/flag_chore/:path_id", { :controller => "chores", :action => "flag" })

  # Tick or untick one step of a chore's checklist.
  post("/need_chore/:path_id", { :controller => "chores", :action => "need" })

  post("/toggle_chore_step/:path_id", { :controller => "chore_steps", :action => "toggle" })

  #------------------------------

  # Who does what, and when
  get("/schedule", { :controller => "schedules", :action => "index" })

  #------------------------------
  # My household

  # Daily reminder emails, called by GitHub Actions with a secret token (not a page)
  post("/send_reminders", { :controller => "reminders", :action => "create" })

  get("/household", { :controller => "households", :action => "show" })
  get("/household/edit", { :controller => "households", :action => "edit" })
  post("/modify_household", { :controller => "households", :action => "update" })
  post("/insert_household", { :controller => "households", :action => "create" })
  post("/leave_household", { :controller => "households", :action => "leave" })

  # Asking to join with an invite code (the leader accepts or declines)
  post("/request_to_join", { :controller => "households", :action => "request_to_join" })
  post("/cancel_join_request", { :controller => "households", :action => "cancel_request" })

  # Leader only
  post("/accept_join_request/:path_id", { :controller => "households", :action => "accept_request" })
  post("/decline_join_request/:path_id", { :controller => "households", :action => "decline_request" })
  post("/insert_dummy_roommate", { :controller => "households", :action => "create_dummy" })
  post("/remove_roommate/:path_id", { :controller => "households", :action => "remove_roommate" })
  post("/make_leader/:path_id", { :controller => "households", :action => "make_leader" })

  #------------------------------
  # Settings

  get("/settings", { :controller => "settings", :action => "index" })
  get("/settings/profile", { :controller => "settings", :action => "profile" })
  post("/update_profile", { :controller => "settings", :action => "update_profile" })
  get("/settings/notifications", { :controller => "settings", :action => "notifications" })
  get("/settings/delete_account", { :controller => "settings", :action => "delete_account" })

  #------------------------------
  # My away dates

  get("/away", { :controller => "away_dates", :action => "edit" })
  post("/update_away_dates", { :controller => "away_dates", :action => "update" })
  post("/clear_away_dates", { :controller => "away_dates", :action => "destroy" })

  #------------------------------
  # ChoreMate as a phone app: what "Add to Home Screen" uses, and notifications

  get("/manifest", { :controller => "rails/pwa", :action => "manifest", :as => :pwa_manifest })
  get("/service-worker", { :controller => "rails/pwa", :action => "service_worker", :as => :pwa_service_worker })

  post("/insert_push_subscription", { :controller => "push_subscriptions", :action => "create" })
  post("/delete_push_subscription", { :controller => "push_subscriptions", :action => "destroy" })

  #------------------------------
  # What ChoreMate stores and why. Public: Google links to it from its sign-in screen.
  get("/privacy", { :controller => "pages", :action => "privacy" })

  #------------------------------
  # Accounts: sign up, sign in, sign out, change email or password

  devise_for :users, :controllers => { :registrations => "accounts", :omniauth_callbacks => "google_sign_ins" }

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Render's health check (healthCheckPath in render.yaml) and the Docker HEALTHCHECK use it.
  get "up" => "rails/health#show", as: :rails_health_check
end
