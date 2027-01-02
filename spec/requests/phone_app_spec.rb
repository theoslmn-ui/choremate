require "rails_helper"

describe "ChoreMate as a phone app", type: :request do
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  let(:endpoint) { "https://web.push.apple.com/abc123" }
  let(:phone_params) { { endpoint_param: endpoint, p256dh_key_param: "key", auth_key_param: "auth" } }
  let(:household) { Household.create!(name: "Maple") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let(:bob) { User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo", household: household) }

  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("VAPID_PUBLIC_KEY").and_return("public")
    allow(ENV).to receive(:[]).with("VAPID_PRIVATE_KEY").and_return("private")
  end

  it "serves the manifest and service worker without signing in" do
    get "/manifest.json"
    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body)).to include("name" => "ChoreMate", "display" => "standalone")

    get "/service-worker.js"
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/javascript")
  end

  it "links the manifest and Home Screen icon" do
    get "/users/sign_in"
    expect(response.body).to include('href="/manifest.json"', 'href="/apple-touch-icon.png"')
  end

  it "needs you to be signed in to turn notifications on" do
    post "/insert_push_subscription", params: phone_params
    expect(response).to redirect_to("/users/sign_in")
    expect(PushSubscription.count).to eq(0)
  end

  it "turns a phone on, then off" do
    sign_in alice
    post "/insert_push_subscription", params: phone_params
    expect(response).to have_http_status(:created)
    expect(alice.push_subscriptions.pluck(:endpoint)).to eq([endpoint])
    expect(enqueued_jobs.map { |job| job["job_class"] }).to eq(["PushNotificationJob"])

    get "/settings/notifications"
    expect(response.body).to include('data-notifications-registered-value="true"')

    post "/delete_push_subscription"
    expect(PushSubscription.count).to eq(0)
  end

  it "refuses addresses that aren't push services" do
    sign_in alice
    ["http://web.push.apple.com/a", "https://localhost/a", "https://evilpush.apple.com.example.com/a", "https://notpush.apple.com/a", "https://web.push.apple.com:8080/a", "nonsense", ""].each do |bad|
      post "/insert_push_subscription", params: phone_params.merge(endpoint_param: bad)
      expect(response).to have_http_status(:unprocessable_entity), bad
    end
    expect(PushSubscription.count).to eq(0)
  end

  it "moves a shared phone to whoever turned it on last" do
    PushSubscription.create!(user: bob, endpoint: endpoint, p256dh_key: "old", auth_key: "old")
    sign_in alice
    post "/insert_push_subscription", params: phone_params
    expect(PushSubscription.sole.user).to eq(alice)
  end

  it "forgets this phone when signing out, but not your other ones" do
    other = PushSubscription.create!(user: alice, endpoint: "#{endpoint}-other", p256dh_key: "k", auth_key: "a")
    post "/users/sign_in", params: { user: { email: alice.email, password: "choremate-demo" } }
    post "/insert_push_subscription", params: phone_params
    delete "/users/sign_out"
    expect(PushSubscription.all).to eq([other])
  end

  it "hides the notification card until the keys are set up" do
    allow(ENV).to receive(:[]).with("VAPID_PUBLIC_KEY").and_return(nil)
    sign_in alice
    get "/settings/notifications"
    expect(response).to redirect_to("/settings")

    follow_redirect!
    expect(response.body).not_to include('href="/settings/notifications"')
    expect(response.body).not_to include("ChoreMate on your phone")
  end

  it "notifies whoever's turn it is when someone else flags a chore" do
    chore = Chore.create!(household: household, name: "Dishes", schedule_type: "scheduled", period: "day", repeat_every: 1, next_due_on: Date.current, current_assignee: bob)
    sign_in alice
    expect { post "/flag_chore/#{chore.id}" }
      .to have_enqueued_job(PushNotificationJob).with(bob, "🚩 Dishes", "Alice says this is urgent. It's your turn.", "/chores/#{chore.id}")
  end

  it "notifies them in other words when a 'when needed' chore needs doing" do
    chore = Chore.create!(household: household, name: "Paper towels", schedule_type: "as_needed", current_assignee: bob)
    sign_in alice
    expect { post "/need_chore/#{chore.id}" }
      .to have_enqueued_job(PushNotificationJob).with(bob, "Paper towels", "Alice says this needs doing. It's your turn, and it's due today.", "/chores/#{chore.id}")
  end
end
