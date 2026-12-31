require "rails_helper"

describe "Due dates and streaks" do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { Household.create!(name: "Maple") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let(:bob) { User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo", household: household) }
  let(:chore) { household.chores.create!(name: "Dishes", schedule_type: "scheduled", period: "day", repeat_every: 2, next_due_on: Date.current) }

  # A Thursday evening, when it's already Friday in UTC.
  before { travel_to Time.zone.local(2026, 12, 31, 21, 0) }

  def did_it(user, days_ago)
    Completion.create!(chore: chore, user: user, completed_at: days_ago.days.ago)
  end

  it "lists a chore's repeats up to the last day" do
    today = Date.current
    expect(chore.due_dates(today + 5)).to eq([today, today + 2, today + 4])

    chore.next_due_on = today + 10
    expect(chore.due_dates(today + 5)).to eq([])
  end

  it "counts a late chore as due today, then keeps to its usual days" do
    today = Date.current
    chore.next_due_on = today - 3
    expect(chore.due_dates(today + 4)).to eq([today, today + 1, today + 3])
  end

  it "counts days in a row for the household, whoever did the chore" do
    expect(household.day_streak).to eq(0)

    did_it(alice, 1)
    did_it(bob, 2)
    did_it(alice, 4)
    expect(household.day_streak).to eq(2)

    did_it(bob, 0)
    expect(household.day_streak).to eq(3)
  end

  # One of `turn`'s turns, done `days_ago` by `user`, `late` days after it was due.
  def past_turn(turn, days_ago, late: 0, user: turn)
    done_at = days_ago.days.ago
    Completion.create!(chore: chore, user: user, turn_user: turn, completed_at: done_at, due_on: done_at.to_date - late)
  end

  it "counts each roommate's turns on time, starting over after a late one" do
    past_turn(alice, 9)
    past_turn(alice, 7, late: 1)
    past_turn(alice, 5)
    past_turn(alice, 3, late: -1) # a day early
    past_turn(bob, 2, late: 2)

    expect(household.on_time_streaks).to eq({ alice.id => 2, bob.id => 0 })
  end

  it "doesn't hurt anyone when a roommate helps out" do
    past_turn(alice, 6)
    past_turn(bob, 5)
    past_turn(alice, 4, user: bob) # Bob covers for Alice on time
    expect(household.on_time_streaks).to eq({ alice.id => 1, bob.id => 1 })

    past_turn(alice, 1, late: 2, user: bob) # Bob does Alice's late chore
    expect(household.on_time_streaks).to eq({ alice.id => 0, bob.id => 1 })
  end

  it "ends the streak of someone whose chore is late right now" do
    past_turn(alice, 4)
    chore.update!(next_due_on: Date.current - 1, current_assignee: alice)
    expect(household.on_time_streaks).to eq({ alice.id => 0 })
  end

  it "remembers the due date and whose turn it was when a chore is done" do
    chore.update!(current_assignee: alice)
    completion = chore.mark_done(bob)
    expect(completion.reload).to have_attributes(user: bob, turn_user: alice, due_on: Date.current)
    expect(completion).to be_on_time

    chore.update!(schedule_type: "as_needed")
    expect(chore.mark_done(bob).due_on).to be_nil

    alice.destroy
    expect(completion.reload.turn_user_id).to be_nil
  end
end
