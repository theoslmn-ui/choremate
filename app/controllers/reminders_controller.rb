class RemindersController < ApplicationController
  # Called once a day by a GitHub Actions schedule (.github/workflows/reminders.yml),
  # so reminders go out without paying for Render's cron jobs.
  #
  # Not for people: there's no page. It needs the secret REMINDERS_TOKEN that Render
  # generates, sent as "Authorization: Bearer <token>".
  skip_before_action(:authenticate_user!)
  skip_forgery_protection

  def create
    expected_token = ENV.fetch("REMINDERS_TOKEN", "")
    given_token = request.headers.fetch("Authorization", "").delete_prefix("Bearer ").strip

    # No token set up, or the wrong one: act as if this URL doesn't exist.
    if expected_token.blank? || !ActiveSupport::SecurityUtils.secure_compare(given_token, expected_token)
      head(:not_found)
      return
    end

    sent = Chore.send_reminders

    render({ :plain => "Sent #{sent.length} reminder emails.\n" })
  end
end
