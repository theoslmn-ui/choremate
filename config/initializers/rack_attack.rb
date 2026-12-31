# A generous per-IP perimeter so one runaway client (or a vulnerability
# scanner) cannot monopolize a 512 MB single-process app, plus a blocklist for
# the WordPress/PHP probes every public hostname receives within days.
#
# Counters live in process memory, not in Solid Cache, so perimeter traffic
# never adds load to the database. They reset on restart and are per instance,
# which is fine for the one-instance free-tier profile this template ships.
if Object.const_defined?("Rack::Attack")
  require Rails.root.join("lib/perimeter_client_ip")

  class Rack::Attack
    # Probes for software this app does not run. Anchored to the end of the
    # path so an Active Storage blob named "photo.php.jpg" is not caught, and
    # Active Storage routes are exempted outright.
    SCANNER_PATTERN = %r{\.php(?:\z|/)|/wp-(?:admin|content|includes|login)|/\.(?:env|git)(?:/|\z)}i

    blocklist("php and wordpress probes") do |req|
      !req.path.start_with?("/rails/active_storage/") && req.path.match?(SCANNER_PATTERN)
    end

    safelist("healthcheck and assets") do |req|
      req.path == "/up" || req.path == "/assets" || req.path.start_with?("/assets/")
    end

    # 300 requests per 5 minutes per IP: a sustained budget, so a burst of tabs
    # is fine. A classroom behind one NAT shares it; raise RACK_ATTACK_LIMIT
    # for shared-IP audiences.
    throttle("requests by ip", limit: ->(_req) { Rails.application.config.x.rack_attack_limit }, period: 300) do |req|
      PerimeterClientIp.call(req)
    end

    # Guessing passwords: 10 tries per account and 30 per IP every 15 minutes. This only
    # slows the sign-in form. We don't use Devise's :lockable, because then anyone who knows
    # your email could lock you out, even where you're already signed in.
    SIGN_IN_PERIOD = 15.minutes.to_i

    throttle("sign-ins by account", limit: 10, period: SIGN_IN_PERIOD) do |req|
      email_from(req) if posting_to?(req, "/users/sign_in")
    end

    throttle("sign-ins by ip", limit: 30, period: SIGN_IN_PERIOD) do |req|
      PerimeterClientIp.call(req) if posting_to?(req, "/users/sign_in")
    end

    # Asking for "reset your password" emails, so nobody can flood someone's inbox.
    throttle("password resets by account", limit: 5, period: 1.hour.to_i) do |req|
      email_from(req) if posting_to?(req, "/users/password")
    end

    # Tidy the path the way Rails does, so "/users//sign_in/" or "/users/sign_in.json" count too.
    def self.posting_to?(req, path)
      tidy_path = ActionDispatch::Journey::Router::Utils.normalize_path(req.path)
      req.post? && tidy_path.match?(/\A#{Regexp.escape(path)}(\.[^\/]*)?\z/)
    end

    # The email someone typed, tidied the way Devise does. Rails reads the form for us, so
    # this sees the same values the app will.
    def self.email_from(req)
      user = ActionDispatch::Request.new(req.env).params["user"]
      user["email"].to_s.strip.downcase.presence if user.is_a?(Hash)
    rescue ActionController::BadRequest, ActionDispatch::Http::Parameters::ParseError
      nil
    end

    self.throttled_responder = ->(request) do
      match_data = request.env["rack.attack.match_data"] || {}
      period = match_data.fetch(:period, 60).to_i
      epoch_time = match_data.fetch(:epoch_time, Time.now.to_i).to_i
      retry_after = period - (epoch_time % period)

      # People, not programs, see this one, so make it a readable page.
      if request.env["rack.attack.matched"] != "requests by ip"
        minutes = (retry_after / 60.0).ceil
        page = <<~HTML
          <!DOCTYPE html>
          <html>
            <head>
              <title>Too many tries · ChoreMate</title>
              <meta name="viewport" content="width=device-width,initial-scale=1">
            </head>
            <body style="font-family: system-ui, sans-serif; max-width: 26rem; margin: 4rem auto; padding: 0 1rem;">
              <h1>Too many tries</h1>
              <p>Wait #{minutes} #{"minute".pluralize(minutes)}, then try again.</p>
              <p><a href="/users/sign_in">Back to sign in</a></p>
            </body>
          </html>
        HTML
        next [429, { "content-type" => "text/html; charset=utf-8", "retry-after" => retry_after.to_s }, [page]]
      end

      [429, { "content-type" => "text/plain; charset=utf-8", "retry-after" => retry_after.to_s },
       ["Rate limit exceeded. Try again in #{retry_after} seconds.\n"]]
    end
  end

  Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new(size: 8.megabytes)
  Rails.application.config.x.rack_attack_limit = Integer(ENV.fetch("RACK_ATTACK_LIMIT", "300"), 10)
end
