# Resend sends ChoreMate's emails in production (see config/environments/production.rb).
# The key lives only in Render's environment variables, never in the code.
Resend.api_key = ENV["RESEND_API_KEY"]
