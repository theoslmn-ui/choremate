require "rails_helper"

describe "The main pages", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:household) { Household.create!(name: "Maple") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let(:zed) { User.create!(name: "Zed", email: "zed@example.com", password: "choremate-demo", household: Household.create!(name: "Oak")) }

  def add_chore(name, user, due_on)
    chore = user.household.chores.new(name: name, current_assignee: user, schedule_type: "scheduled", period: "week", repeat_every: 1, next_due_on: due_on)
    chore.save!
    return chore
  end

  it "puts late chores under today on the schedule, and leaves out other households" do
    add_chore("Mop the hall", alice, Date.current - 2)
    add_chore("Paint the fence", alice, Date.current + 20)
    add_chore("Secret chore", zed, Date.current)
    sign_in alice

    ["week", "list", "calendar", "nonsense"].each do |view|
      get "/schedule", params: { view: view }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Mop the hall", "2 days late")
      expect(response.body).not_to include("Secret chore")
    end

    get "/schedule", params: { view: "list" }
    expect(response.body).to include("Weekly", "Paint the fence")
  end

  it "shows only this household's scores and history" do
    add_chore("Mop the hall", alice, Date.current).mark_done(alice)
    add_chore("Secret chore", zed, Date.current).mark_done(zed)
    sign_in alice

    get "/household", params: { who: zed.id }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Mop the hall", "1 chore")
    expect(response.body).not_to include("Secret chore", "Zed")
  end

  it "shows a picked day in the calendar, and copes with silly dates" do
    add_chore("Paint the fence", alice, Date.current + 40)
    sign_in alice

    get "/schedule", params: { view: "calendar", day: (Date.current + 40).iso8601 }
    expect(response.body).to include("Paint the fence", (Date.current + 40).strftime("%B %Y"))

    ["9999-12-31", "0001-01-01", "2027-02-31", "hello"].each do |day|
      get "/schedule", params: { view: "calendar", day: day }
      expect(response).to have_http_status(:ok)
    end
  end

  it "sends people without a household back home" do
    sign_in User.create!(name: "Gina", email: "gina@example.com", password: "choremate-demo")

    get "/schedule"
    expect(response).to redirect_to("/")
    get "/"
    expect(response).to have_http_status(:ok)
  end

  it "shows whose turn it is on the home page, with a button to mark it done" do
    chore = add_chore("Mop the hall", alice, Date.current)
    sign_in alice

    get "/"
    expect(response.body).to include("Mop the hall", "Due today", "Your turn", "/complete_chore/#{chore.id}")
  end
end
