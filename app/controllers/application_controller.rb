class ApplicationController < ActionController::Base
  # Everyone must be signed in to see any page. Devise's own sign-in and sign-up
  # pages are let through automatically.
  before_action(:authenticate_user!)

  # Devise only accepts email and password from its forms. Allow our name column too.
  before_action(:configure_permitted_parameters, { :if => :devise_controller? })

  # Signing out also turns off notifications on this phone, so the next person to use it
  # doesn't get yours.
  before_action(:forget_this_phone, { :if => :signing_out? })

  def signing_out?
    return devise_controller? && controller_name == "sessions" && action_name == "destroy"
  end

  def forget_this_phone
    PushSubscription.where({ :id => cookies.signed[:push_subscription_id], :user_id => current_user&.id }).destroy_all
    cookies.delete(:push_subscription_id)
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end
end
