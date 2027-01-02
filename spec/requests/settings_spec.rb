require "rails_helper"

describe "Settings", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:household) { Household.create!(name: "Maple") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let(:gina) { User.create!(name: "Gina", email: "gina@example.com", password: "choremate-demo", google_uid: "g-1", password_set: false) }

  it "opens every page, with or without a household" do
    [alice, gina].each do |user|
      sign_in user

      ["/settings", "/settings/profile", "/settings/delete_account", "/users/edit", "/away"].each do |page|
        get page
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('href="/settings/profile"')
      end
    end
  end

  it "saves a name and avatar without asking for a password" do
    sign_in alice
    post "/update_profile", params: { name_param: " Ali ", avatar_param: "🦊" }
    expect(response).to redirect_to("/settings")
    expect(alice.reload).to have_attributes(name: "Ali", avatar: "🦊")

    get "/household"
    expect(response.body).to include("🦊")

    post "/update_profile", params: { name_param: "Ali", avatar_param: "" }
    expect(alice.reload.avatar).to eq("")
  end

  it "opens the profile from the circle until an avatar is picked, then Settings" do
    circle = ->(path) { /<a href="#{path}" class="cm-me"/ }

    sign_in alice
    get "/"
    expect(response.body).to match(circle.call("/settings/profile"))

    # The first letter counts as a pick too.
    ["", "🦊"].each do |avatar|
      post "/update_profile", params: { name_param: "Alice", avatar_param: avatar }
      get "/"
      expect(response.body).to match(circle.call("/settings"))
    end
  end

  it "refuses a blank name or an avatar that isn't on the list" do
    sign_in alice
    [{ name_param: " ", avatar_param: "" }, { name_param: "Ali", avatar_param: "<b>hi</b>" }].each do |bad|
      post "/update_profile", params: bad
      expect(response).to have_http_status(:unprocessable_entity)
    end
    expect(alice.reload).to have_attributes(name: "Alice", avatar: nil)
  end

  it "asks people with a password for it, and offers Google people one instead" do
    sign_in alice
    get "/users/edit"
    expect(response.body).to include("You sign in with a password", "user[email]", "user[current_password]")

    sign_in gina
    get "/users/edit"
    expect(response.body).to include("You sign in with Google", "Add a password")
    expect(response.body).not_to include("user[email]", "user[current_password]")
  end

  it "doesn't let Google people change their email until they have a password" do
    sign_in gina
    put "/users", params: { user: { email: "new@example.com" } }
    expect(gina.reload.email).to eq("gina@example.com")
  end
end
