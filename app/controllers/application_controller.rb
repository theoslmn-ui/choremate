class ApplicationController < ActionController::Base
  # Everyone must be signed in to see any page. Devise's own sign-in and sign-up
  # pages are let through automatically.
  before_action(:authenticate_user!)

  # Devise only accepts email and password from its forms. Allow our name column too.
  before_action(:configure_permitted_parameters, { :if => :devise_controller? })

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end
end
