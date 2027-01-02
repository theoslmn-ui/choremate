require "rails_helper"

describe "The main pages", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:household) { Household.create!(name: "Maple") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let(:zed) { User.create!(name: "Zed", email: "zed@example.com", password: "choremate-demo", household: Household.create!(name: "Oak")) }

  # Each heading on the home page, with what its chores say.
  def home_sections
    page = Nokogiri::HTML(response.body)
    return page.css(".cm-section-title").to_h { |title| [title.text.squish, title.next_element.css(".cm-chore-meta").text.squish] }
  end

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

  it "makes late and due today stand out, each in its own way" do
    add_chore("Mop the hall", alice, Date.current - 2)
    add_chore("Dust", alice, Date.current)
    add_chore("Vacuum", alice, Date.current + 1)
    sign_in alice

    get "/"
    page = Nokogiri::HTML(response.body)
    expect(page.css(".cm-pill-late").map(&:text)).to eq(["2 days late"])
    expect(page.css(".cm-chore-meta .cm-pill-today").map(&:text)).to eq(["Due today"])
    expect(page.css(".cm-chore-meta span:not(.cm-pill)").map(&:text)).to include("Due tomorrow")

    get "/schedule", params: { view: "list" }
    expect(Nokogiri::HTML(response.body).css(".cm-pill-late").map(&:text)).to eq(["2 days late"])
  end

  it "makes a 'when needed' chore due, then lets it be flagged as urgent" do
    chore = household.chores.create!(name: "Paper towels", schedule_type: "as_needed", current_assignee: alice)
    sign_in alice

    get "/chores/#{chore.id}"
    expect(response.body).to include("Needs doing")
    expect(response.body).not_to include("/flag_chore/")
    post "/flag_chore/#{chore.id}"
    expect(chore.reload).not_to be_flagged

    post "/need_chore/#{chore.id}"
    follow_redirect!
    expect(response.body).to include("is due today", "You said it needs doing", "Not needed yet", "Flag as urgent")

    get "/"
    expect(home_sections).to eq("Due today 1" => "Your turn You said it needs doing Due today")

    chore.update!(needed_at: 2.days.ago)
    post "/flag_chore/#{chore.id}"
    get "/"
    expect(home_sections).to eq("Urgent 1" => "Your turn You said it needs doing 🚩 Urgent 2 days late")

    ["/chores/#{chore.id}", "/schedule?view=week", "/schedule?view=list", "/schedule?view=calendar"].each do |path|
      get path
      expect(response.body).to include("Paper towels", "2 days late", "🚩 Urgent")
    end

    post "/need_chore/#{chore.id}"
    expect(chore.reload).to have_attributes(status: "as_needed", flagged_at: nil)
  end

  it "won't say a chore with a schedule needs doing, or touch another household's" do
    mine = add_chore("Mop the hall", alice, Date.current + 3)
    theirs = zed.household.chores.create!(name: "Secret chore", schedule_type: "as_needed")
    sign_in alice

    [mine, theirs].each do |chore|
      post "/need_chore/#{chore.id}"
      expect(chore.reload.needed_at).to be_nil
    end
  end

  it "lets only the leader change the household's name and icon" do
    household.update!(leader: alice)
    sign_in alice
    get "/"
    expect(Nokogiri::HTML(response.body).css("a.cm-household").text).to include("🏠", "Maple")

    get "/household/edit"
    expect(response.body).to include("Pick an icon")
    post "/modify_household", params: { "name_param" => " Maple St ", "icon_param" => "🏰" }
    expect(household.reload).to have_attributes(name: "Maple St", icon: "🏰")
    get "/"
    expect(Nokogiri::HTML(response.body).css("a.cm-household").text).to include("🏰", "Maple St")

    [{ "name_param" => "" }, { "name_param" => "Oak", "icon_param" => "<b>" }].each do |bad|
      post "/modify_household", params: bad
      expect(response).to have_http_status(:unprocessable_entity)
    end

    household.update!(leader: nil)
    get "/household/edit"
    expect(response).to redirect_to("/household")
    post "/modify_household", params: { "name_param" => "Mine now" }
    expect(household.reload.name).to eq("Maple St")
  end

  it "shows whose turn it is on the home page, with a button to mark it done" do
    chore = add_chore("Mop the hall", alice, Date.current)
    sign_in alice

    get "/"
    expect(response.body).to include("Mop the hall", "Due today", "Your turn", "/complete_chore/#{chore.id}")
  end
end
