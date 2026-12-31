# Devise's sign-up and Settings pages, with one change: people who signed up with Google
# have no password, so don't ask them for it when they save changes.
class AccountsController < Devise::RegistrationsController
  protected

  def update_resource(the_user, the_params)
    if the_user.password_set
      return super
    end

    the_params = the_params.except(:current_password)

    # Left blank means "still no password".
    if the_params[:password].blank? && the_params[:password_confirmation].blank?
      the_params = the_params.except(:password, :password_confirmation)
    end

    return the_user.update(the_params)
  end
end
