# Called by notifications_controller.js when someone turns notifications on or off
# for the phone they're holding.
class PushSubscriptionsController < ApplicationController
  def create
    endpoint = params.fetch("endpoint_param", "")

    # The same phone again (maybe a different roommate signed in on it)? Reuse its row.
    the_subscription = PushSubscription.find_or_initialize_by({ :endpoint => endpoint })
    the_subscription.user_id = current_user.id
    the_subscription.p256dh_key = params.fetch("p256dh_key_param", "")
    the_subscription.auth_key = params.fetch("auth_key_param", "")

    if PushSubscription.available? && the_subscription.save
      # Remember which phone this is, so signing out can turn it off.
      cookies.signed.permanent[:push_subscription_id] = { :value => the_subscription.id, :httponly => true }

      PushNotificationJob.perform_later(current_user, "Notifications are on 🎉", "ChoreMate will let you know when it's your turn.", "/")
      head(:created)
    else
      head(:unprocessable_entity)
    end
  end

  def destroy
    forget_this_phone
    head(:no_content)
  end
end
