# == Schema Information
#
# Table name: push_subscriptions
#
#  id         :bigint           not null, primary key
#  auth_key   :string
#  endpoint   :text
#  p256dh_key :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
#
# Indexes
#
#  index_push_subscriptions_on_endpoint  (endpoint) UNIQUE
#
# One phone (or browser) that someone turned notifications on for.
# The endpoint is the address Apple, Google, etc. gave us for reaching that phone;
# the two keys lock each message so only that phone can read it.
class PushSubscription < ApplicationRecord
  validates(:endpoint, presence: true, uniqueness: true)
  validates(:p256dh_key, presence: true)
  validates(:auth_key, presence: true)
  validate(:endpoint_is_a_push_service)

  belongs_to(:user, class_name: "User", foreign_key: "user_id")

  # The only places we'll send notifications to. The endpoint comes from the browser, so
  # without this someone could make our server call any address they like.
  PUSH_SERVICES = ["push.apple.com", "fcm.googleapis.com", "push.services.mozilla.com", "notify.windows.com"]

  # Notifications need a pair of keys, set in Render (see the README). Until then they're off.
  def self.available?
    return ENV["VAPID_PUBLIC_KEY"].present? && ENV["VAPID_PRIVATE_KEY"].present?
  end

  # Show a notification on this phone. Tapping it opens `path`.
  # Returns true if the push service took it; a failure is logged, never raised.
  def deliver(title, body, path)
    WebPush.payload_send(
      message: { :title => title, :body => body, :path => path }.to_json,
      endpoint: self.endpoint,
      p256dh: self.p256dh_key,
      auth: self.auth_key,
      ttl: 1.day.to_i,
      urgency: "high",
      open_timeout: 5,
      read_timeout: 5,
      vapid: {
        subject: "https://#{ActionMailer::Base.default_url_options.fetch(:host)}",
        public_key: ENV.fetch("VAPID_PUBLIC_KEY"),
        private_key: ENV.fetch("VAPID_PRIVATE_KEY")
      }
    )

    return true
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
    # They deleted the app or turned notifications off, so forget this phone.
    self.destroy
    return false
  rescue StandardError => error
    Rails.logger.error("Notification to phone #{self.id} failed: #{error.class}")
    return false
  end

  private

  def endpoint_is_a_push_service
    address = URI.parse(self.endpoint.to_s)
    known = PUSH_SERVICES.any? { |a_host| address.host == a_host || address.host.to_s.end_with?(".#{a_host}") }

    if address.scheme != "https" || address.port != 443 || !known
      errors.add(:endpoint, "isn't a push service we know")
    end
  rescue URI::InvalidURIError
    errors.add(:endpoint, "isn't a web address")
  end
end
