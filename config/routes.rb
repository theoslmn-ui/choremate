Rails.application.routes.draw do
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
