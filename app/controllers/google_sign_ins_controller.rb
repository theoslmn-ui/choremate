# Where Google sends people back to after "Continue with Google" or "Connect Google".
class GoogleSignInsController < Devise::OmniauthCallbacksController
  def google_oauth2
    google = request.env["omniauth.auth"]

    if google.nil? || !google.info.email_verified
      failure
      return
    end

    if user_signed_in?
      connect(google)
      return
    end

    the_user = User.find_by({ :google_uid => google.uid })

    # An account already uses this email, but isn't connected to Google. Don't just let
    # them in: we never checked that whoever made that account owns the email address.
    if the_user.nil? && User.exists?({ :email => google.info.email.downcase })
      redirect_to("/users/sign_in", { :alert => "You already have an account with #{google.info.email}. Sign in with your password, then connect Google on the Settings page." })
      return
    end

    the_user ||= User.create_from_google(google)

    if the_user.persisted?
      # Stay signed in, like "Remember me".
      the_user.remember_me = true
      sign_in_and_redirect(the_user, { :event => :authentication })
    else
      failure
    end
  end

  # They pressed cancel, or something went wrong at Google.
  def failure
    if user_signed_in?
      back_to = "/users/edit"
    else
      back_to = "/users/sign_in"
    end

    redirect_to(back_to, { :alert => "Google sign-in didn't work. Please try again." })
  end

  private

  # Already signed in, so this came from "Connect Google" on the Settings page.
  def connect(google)
    if User.where.not({ :id => current_user.id }).exists?({ :google_uid => google.uid })
      redirect_to("/users/edit", { :alert => "That Google account is already connected to another ChoreMate account." })
      return
    end

    current_user.update_column(:google_uid, google.uid)
    redirect_to("/users/edit", { :notice => "Google is connected. You can use it to sign in from now on." })
  end
end
