if Rails.env.development?
  if defined?(DevToolbar)
    DevToolbar.configure do |config|
      config.links = [
        { name: "Routes", path: "/rails/info/routes" },
        { name: "Database", path: "/rails/db" }
      ]
    end

    # The toolbar crashes on the redirect to Google, so keep it out of those requests.
    DevToolbar::Middleware.prepend(Module.new do
      def call(env)
        env["PATH_INFO"].start_with?("/users/auth/") ? @app.call(env) : super
      end
    end)
  end
end
