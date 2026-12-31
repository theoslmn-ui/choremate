# The Settings menu and its smaller pages. Two rows lead elsewhere: Away dates
# (away_dates_controller) and Signing in (accounts_controller).
class SettingsController < ApplicationController
  def index
    render({ :template => "settings_templates/index" })
  end

  def profile
    @the_user = current_user
    render({ :template => "settings_templates/profile" })
  end

  # Name and avatar. Unlike the email and password, these don't need the current password.
  def update_profile
    # A separate copy, so the top of the page keeps the old name if the new one isn't allowed.
    @the_user = User.find(current_user.id)
    @the_user.name = params.fetch("name_param", "").strip
    @the_user.avatar = params.fetch("avatar_param", "").presence

    if @the_user.save
      redirect_to("/settings", { :notice => "Profile saved." })
    else
      render({ :template => "settings_templates/profile", :status => :unprocessable_entity })
    end
  end

  def notifications
    if PushSubscription.available?
      render({ :template => "settings_templates/notifications" })
    else
      redirect_to("/settings", { :alert => "Notifications aren't set up on this server." })
    end
  end

  def delete_account
    render({ :template => "settings_templates/delete_account" })
  end
end
