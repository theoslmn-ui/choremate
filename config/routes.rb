Rails.application.routes.draw do
  get("/", { :controller => "chores", :action => "index" })

  # My away dates
  get("/away", { :controller => "away_dates", :action => "edit" })
  post("/update_away_dates", { :controller => "away_dates", :action => "update" })
  post("/clear_away_dates", { :controller => "away_dates", :action => "destroy" })

  # Routes for the Completion resource:

  # CREATE
  post("/insert_completion", { :controller => "completions", :action => "create" })

  # READ
  get("/completions", { :controller => "completions", :action => "index" })

  get("/completions/:path_id", { :controller => "completions", :action => "show" })

  # UPDATE

  post("/modify_completion/:path_id", { :controller => "completions", :action => "update" })

  # DELETE
  get("/delete_completion/:path_id", { :controller => "completions", :action => "destroy" })

  #------------------------------

  # Routes for the Chore step resource:

  # Tick or untick one step of a chore's checklist.
  post("/toggle_chore_step/:path_id", { :controller => "chore_steps", :action => "toggle" })

  # CREATE
  post("/insert_chore_step", { :controller => "chore_steps", :action => "create" })

  # READ
  get("/chore_steps", { :controller => "chore_steps", :action => "index" })

  get("/chore_steps/:path_id", { :controller => "chore_steps", :action => "show" })

  # UPDATE

  post("/modify_chore_step/:path_id", { :controller => "chore_steps", :action => "update" })

  # DELETE
  get("/delete_chore_step/:path_id", { :controller => "chore_steps", :action => "destroy" })

  #------------------------------

  # Routes for the Chore resource:

  # Mark a chore done: records who did it and passes the turn on.
  post("/complete_chore/:path_id", { :controller => "chores", :action => "complete" })

  # Flag a chore so whoever's turn it is knows it needs doing now; again to remove the flag.
  post("/flag_chore/:path_id", { :controller => "chores", :action => "flag" })

  # The add and edit forms. "/chores/new" must come before "/chores/:path_id",
  # or Rails would think "new" is a chore's id.
  get("/chores/new", { :controller => "chores", :action => "new" })
  get("/chores/:path_id/edit", { :controller => "chores", :action => "edit" })

  # CREATE
  post("/insert_chore", { :controller => "chores", :action => "create" })

  # READ
  get("/chores", { :controller => "chores", :action => "index" })

  get("/chores/:path_id", { :controller => "chores", :action => "show" })

  # UPDATE

  post("/modify_chore/:path_id", { :controller => "chores", :action => "update" })

  # DELETE
  get("/delete_chore/:path_id", { :controller => "chores", :action => "destroy" })

  #------------------------------

  # Routes for the Household resource:

  # CREATE
  post("/insert_household", { :controller => "households", :action => "create" })

  # READ
  get("/households", { :controller => "households", :action => "index" })

  get("/households/:path_id", { :controller => "households", :action => "show" })

  # UPDATE

  post("/modify_household/:path_id", { :controller => "households", :action => "update" })

  # DELETE
  get("/delete_household/:path_id", { :controller => "households", :action => "destroy" })

  #------------------------------

  devise_for :users
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Render's health check (healthCheckPath in render.yaml) and the Docker HEALTHCHECK use it.
  get "up" => "rails/health#show", as: :rails_health_check

  # This is a blank app! Pick your first screen, build out the RCAV, and go from there. E.g.:
  # get("/your_first_screen", { :controller => "pages", :action => "first" })
end
