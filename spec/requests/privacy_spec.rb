require "rails_helper"

describe "The privacy page", type: :request do
  it "is public, and linked from the sign-in page" do
    get "/privacy"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("What ChoreMate stores")

    get "/users/sign_in"
    expect(response.body).to include('href="/privacy"')
  end

  it "leaves the rest of the app behind sign-in" do
    ["/", "/household", "/away", "/users/edit", "/settings", "/settings/profile"].each do |page|
      get page
      expect(response).to redirect_to("/users/sign_in")
    end
  end
end
