# rails-8-template

For your AppDev Projects!

## Deploying

The app is pre-configured for Render's free tier with an external Neon Postgres
database; the walkthrough is the [Deploying a Rails App to Render](https://learn.firstdraft.com/lessons/215-rails-on-render)
lesson, and the reasons behind each setting are in
[Configuring Rails for Render's Free Tier](https://learn.firstdraft.com/lessons/875-configuring-rails-for-render-free-tier).

Environment variables in production:

| Key | Who sets it | What it does |
|---|---|---|
| `DATABASE_URL` | you, once, when Render creates the Blueprint | Your Neon **direct** connection string (no `-pooler` in the hostname) |
| `SECRET_KEY_BASE` | Render generates it | Signs cookies and sessions; no `config/master.key` is needed |
| `ROLLBAR_ACCESS_TOKEN` | you, optional | Turns on error reporting to [Rollbar](https://rollbar.com); without it Rollbar stays silent |
| `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY` | you, optional | Turn on phone notifications (see below); without them the app hides the option |
| `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | you, optional | Turn on "Continue with Google" (see below); without them the button is hidden |
| `WEB_CONCURRENCY`, `RAILS_MAX_THREADS`, `DB_POOL`, `SOLID_QUEUE_IN_PUMA` | `render.yaml` | The single-process, 512 MB memory profile (see `config/puma.rb`) |
| `SOLID_QUEUE_POLL_INTERVAL`, `SOLID_QUEUE_DISPATCH_INTERVAL`, `SOLID_CABLE_POLL_INTERVAL` | optional | Seconds between database polls in production (default 5, 5, 1); lower them only if you can afford the bandwidth |
| `SOLID_CACHE_MAX_SIZE_MB` | optional | Cache budget inside the shared database (default 64) |
| `RACK_ATTACK_LIMIT` | optional | Requests allowed per IP per five minutes (default 300) |

Add `healthCheckPath: /up` under the web service in `render.yaml` so Render waits for
Rails to boot before sending visitors; the `/up` route is already in `config/routes.rb`.

## ChoreMate on your phone

On an iPhone (iOS 16.4 or later), open the site in Safari, tap Share, then **Add to Home Screen**.
Open ChoreMate from the Home Screen, sign in, and turn on notifications in Settings, under Notifications.

Notifications need one pair of keys. Make them once with `npx web-push generate-vapid-keys`, then
paste both into Render's Environment tab as `VAPID_PUBLIC_KEY` and `VAPID_PRIVATE_KEY`. Keep the
private key out of the code, and don't change the pair later: everyone would have to turn
notifications on again.

## Signing in with Google

1. In [Google Cloud Console](https://console.cloud.google.com), create a project and set up its OAuth
   consent screen (Google Auth Platform) for **External** users, with the app name and your email.
2. Create an OAuth client of type **Web application** with this authorized redirect URI:
   `https://YOUR-APP.onrender.com/users/auth/google_oauth2/callback`
3. Paste its ID and secret into Render's Environment tab as `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`.
4. Publish the consent screen. Until then, only the test users you list can sign in.

Someone who already has a ChoreMate account signs in with their password once, then connects Google
in Settings, under Signing in.

All files are covered by the MIT license, see [LICENSE.txt](LICENSE.txt).
