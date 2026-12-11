class ApplicationMailer < ActionMailer::Base
  # Who reminder emails come from. Resend's test sender works until you verify your own domain.
  default from: ENV.fetch("MAILER_FROM", "ChoreMate <onboarding@resend.dev>")
  layout "mailer"
end
