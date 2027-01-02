require "rails_helper"

describe "When needed chores" do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { Household.create!(name: "Maple") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let(:bob) { User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo", household: household) }
  let(:chore) { household.chores.create!(name: "Paper towels", schedule_type: "as_needed", current_assignee: bob) }

  # Late evening, when it's already the next day in UTC.
  before { travel_to Time.zone.local(2027, 1, 5, 21) }
  after { travel_back }

  def needs_doing
    chore.update!(needed_at: Time.current, needed_by: alice)
  end

  it "has no due date until someone says it needs doing, then it's due that day and late after it" do
    expect(chore).to have_attributes(due_on: nil, status: "as_needed")
    expect(chore.due_dates(Date.current + 7)).to eq([])

    needs_doing
    expect(chore).to have_attributes(due_on: Date.new(2027, 1, 5), status: "today")
    expect(chore.due_dates(Date.current + 7)).to eq([Date.new(2027, 1, 5)])

    travel 1.day
    expect(chore.status).to eq("overdue")
    expect(chore.due_dates(Date.current + 7)).to eq([Date.new(2027, 1, 6)])
  end

  it "sends late reminders, unless they're turned off" do
    expect(Chore.send_reminders).to eq([])
    needs_doing
    expect(Chore.send_reminders).to eq([])

    travel 2.days
    expect(Chore.send_reminders).to eq(["Overdue: Paper towels -> Bob"])
    expect(ActionMailer::Base.deliveries.last.subject).to eq("Overdue: Paper towels (2 days late)")
    expect(Chore.send_reminders).to eq([])

    chore.reload.update!(overdue_remind_every_days: nil, overdue_reminded_at: nil)
    expect(Chore.send_reminders).to eq([])
  end

  it "counts towards streaks, and has no due date again once it's done" do
    needs_doing
    expect(chore.mark_done(bob)).to be_on_time
    expect(chore).to have_attributes(due_on: nil, status: "as_needed")

    chore.update!(current_assignee: bob)
    needs_doing
    expect(household.reload.on_time_streaks[bob.id]).to eq(1)
    travel 1.day
    expect(household.reload.on_time_streaks[bob.id]).to eq(0)
  end

  it "emails whoever's turn it is, without calling it a flag" do
    needs_doing
    email = ChoreMailer.needs_doing(chore)
    expect(email.subject).to eq("Needs doing: Paper towels")
    expect(email.text_part.decoded).to include("Alice says this needs doing").and(satisfy { |text| !text.include?("flagged") })
  end

  it "can be flagged as urgent too, and is still due, late and reminded about" do
    needs_doing
    chore.update!(flagged_at: Time.current, flagged_by: alice)
    expect(chore).to have_attributes(status: "flagged", due_on: Date.new(2027, 1, 5))

    travel 1.day
    expect(Chore.send_reminders).to eq(["Overdue: Paper towels -> Bob"])

    chore.reload.mark_done(bob)
    expect(chore.reload).to have_attributes(flagged_at: nil, flagged_by: nil, needed_at: nil, needed_by: nil)
  end

  it "forgets who said so when they delete their account" do
    needs_doing
    alice.destroy
    expect(chore.reload).to have_attributes(needed_by: nil, status: "today")
  end
end
