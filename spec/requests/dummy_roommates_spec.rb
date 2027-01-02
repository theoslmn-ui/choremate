require "rails_helper"

describe "Dummy roommates", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:household) { Household.create!(name: "Test") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let(:bob) { User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo", household: household) }

  before { household.update!(leader: alice) }

  def chore_for(user)
    Chore.create!(household: household, name: "Dishes", schedule_type: "scheduled", period: "week", repeat_every: 1,
                  next_due_on: Date.current, current_assignee: user)
  end

  it "lets the leader generate them in one click, up to a limit" do
    sign_in alice
    get "/household"
    expect(response.body).to include("Generate a dummy roommate")

    6.times { post "/insert_dummy_roommate" }
    dummies = household.users.where(dummy: true)
    expect(dummies.count).to eq(5)
    expect(dummies.order(:id).pluck(:name)).to eq(["Dummy 1", "Dummy 2", "Dummy 3", "Dummy 4", "Dummy 5"])

    # A new one takes the number that's free.
    dummies.find_by(name: "Dummy 2").destroy
    post "/insert_dummy_roommate"
    expect(dummies.order(:id).last.name).to eq("Dummy 2")

    get "/household"
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("/make_leader/")
  end

  it "is only for the leader" do
    sign_in bob
    post "/insert_dummy_roommate"
    expect(User.where(dummy: true)).to be_empty
    get "/household"
    expect(response.body).not_to include("Generate a dummy roommate")
  end

  it "never lets anyone sign in as one, even with the right password" do
    dummy = User.create_dummy(household)
    dummy.update!(password: "choremate-demo")
    post "/users/sign_in", params: { user: { email: dummy.email, password: "choremate-demo" } }
    get "/household"
    expect(response).to redirect_to("/users/sign_in")
  end

  it "sends them no emails" do
    chore = chore_for(User.create_dummy(household))
    expect(Chore.send_reminders).to be_empty

    sign_in alice
    expect { post "/flag_chore/#{chore.id}" }.not_to have_enqueued_job
    expect(chore.reload).to be_flagged
  end

  it "can be marked as having done their own chore, but real roommates can't" do
    dummy = User.create_dummy(household)
    sign_in alice
    chore = chore_for(dummy)
    get "/chores/#{chore.id}"
    expect(response.body).to include("Done by #{dummy.name}")
    post "/complete_chore/#{chore.id}", params: { for_dummy_param: "yes" }
    expect(chore.completions.last.user).to eq(dummy)

    other = chore_for(bob)
    post "/complete_chore/#{other.id}", params: { for_dummy_param: "yes" }
    expect(other.completions.last.user).to eq(alice)
  end

  it "deletes one that's removed and passes on their chores, and won't make one leader" do
    dummy = User.create_dummy(household)
    chore = chore_for(dummy)
    sign_in alice
    post "/make_leader/#{dummy.id}"
    expect(household.reload.leader).to eq(alice)

    post "/remove_roommate/#{dummy.id}"
    expect(User.exists?(dummy.id)).to be(false)
    expect(chore.reload.current_assignee).to eq(alice)
  end

  it "passes on a real person's chores too when they delete their account" do
    chore = chore_for(bob)
    alice
    sign_in bob
    delete "/users"
    expect(User.exists?(bob.id)).to be(false)
    expect(chore.reload.current_assignee).to eq(alice)
  end

  it "passes the lead to a real person, and deletes dummies once no real person is left" do
    User.create_dummy(household)
    bob
    sign_in alice
    post "/leave_household"
    expect(household.reload.leader).to eq(bob)
    expect(household.users.where(dummy: true).count).to eq(1)

    bob.reload.destroy
    expect(User.where(dummy: true)).to be_empty
    expect(household.reload.leader).to be_nil
  end
end
