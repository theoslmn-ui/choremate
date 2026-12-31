# Sends a notification to all of someone's phones, without making the page wait for it.
class PushNotificationJob < ApplicationJob
  queue_as :default

  # If they delete their account first, there's nobody to notify.
  discard_on ActiveJob::DeserializationError

  def perform(user, title, body, path)
    user.notify_phones(title, body, path)
  end
end
