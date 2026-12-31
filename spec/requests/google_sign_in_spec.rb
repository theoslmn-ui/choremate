require "rails_helper"

describe "Signing in with Google", type: :request do
  include Devise::Test::IntegrationHelpers

  before do
    # Outside production, routes load on the first request, which is too late for OmniAuth.
    Rails.application.reload_routes_unless_loaded
    OmniAuth.config.test_mode = true
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  def google_says(uid: "g-1", email: "alice@example.com", name: "Alice", email_verified: true)
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: uid, info: { email: email, name: name, email_verified: email_verified }
    )
  end

  def continue_with_google
    post "/users/auth/google_oauth2"
    follow_redirect!
  end

  def alice(**extra)
    User.create!({ name: "Alice", email: "alice@example.com", password: "choremate-demo" }.merge(extra))
  end

  it "makes an account the first time, and signs into the same one after that" do
    google_says
    continue_with_google
    expect(response).to redirect_to("/")
    expect(User.sole).to have_attributes(name: "Alice", email: "alice@example.com", google_uid: "g-1", password_set: false)
    expect(cookies["remember_user_token"]).to be_present

    delete "/users/sign_out"
    google_says(email: "new-address@example.com")
    continue_with_google
    expect(response).to redirect_to("/")
    get "/users/edit"
    expect(response).to have_http_status(:ok)
    expect(User.count).to eq(1)
  end

  it "doesn't let Google into an existing account just because the email matches" do
    alice
    google_says(email: "Alice@Example.com")
    continue_with_google
    expect(response).to redirect_to("/users/sign_in")
    expect(flash[:alert]).to include("already have an account")
    expect(User.sole.google_uid).to be_nil
    get "/users/edit"
    expect(response).to redirect_to("/users/sign_in")
  end

  it "connects Google from the Account page, then signs in with it" do
    user = alice
    sign_in user
    google_says(email: "other@gmail.com")
    continue_with_google
    expect(response).to redirect_to("/users/edit")
    expect(user.reload).to have_attributes(google_uid: "g-1", email: "alice@example.com", password_set: true)

    delete "/users/sign_out"
    continue_with_google
    expect(response).to redirect_to("/")
  end

  it "won't connect a Google account that someone else is using" do
    User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo", google_uid: "g-1")
    user = alice
    sign_in user
    google_says
    continue_with_google
    expect(flash[:alert]).to include("already connected")
    expect(user.reload.google_uid).to be_nil
  end

  it "refuses emails Google hasn't verified, and cancelled sign-ins" do
    google_says(email_verified: false)
    continue_with_google
    expect(response).to redirect_to("/users/sign_in")

    OmniAuth.config.mock_auth[:google_oauth2] = :access_denied
    continue_with_google
    follow_redirect! if response.location.include?("/auth/")
    expect(response).to redirect_to("/users/sign_in")
    expect(User.count).to eq(0)
  end

  it "can't be started by a link" do
    get "/users/auth/google_oauth2"
    expect(response).to have_http_status(:not_found)
  end

  it "lets Google people change their name without a password, then pick one" do
    user = alice(google_uid: "g-1", password_set: false)
    sign_in user
    get "/users/edit"
    expect(response.body).not_to include("current_password")

    put "/users", params: { user: { name: "Ali", email: user.email, password: "", password_confirmation: "" } }
    expect(user.reload).to have_attributes(name: "Ali", password_set: false)

    put "/users", params: { user: { name: "Ali", email: user.email, password: "new-secret-1", password_confirmation: "new-secret-1" } }
    expect(user.reload.password_set).to be(true)
    expect(user.valid_password?("new-secret-1")).to be(true)
  end

  it "still asks everyone else for their current password" do
    user = alice
    sign_in user
    put "/users", params: { user: { name: "Hacked", email: user.email } }
    expect(user.reload.name).to eq("Alice")
    put "/users", params: { user: { name: "Ali", email: user.email, password: "", password_confirmation: "", current_password: "choremate-demo" } }
    expect(user.reload.name).to eq("Ali")
  end

  it "shows the button only when Google is set up" do
    ["/users/sign_in", "/users/sign_up"].each do |page|
      get page
      expect(response.body).to include("Continue with Google")
    end

    allow(User).to receive(:google_sign_in_available?).and_return(false)
    ["/users/sign_in", "/users/sign_up"].each do |page|
      get page
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Google")
    end
  end

  it "keeps the sign-up page free of links it does not need" do
    get "/users/sign_up"
    expect(response.body).to include("Log in")
    expect(response.body).not_to include("Forgot your password?")
  end
end
