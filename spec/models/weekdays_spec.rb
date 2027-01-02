require "rails_helper"

describe "Chores on chosen weekdays", type: :model do
  include ActiveSupport::Testing::TimeHelpers

  after { travel_back }

  let(:household) { Household.create!(name: "Maple") }
  let(:alice) { User.create!(name: "Alice", email: "alice@example.com", password: "choremate-demo", household: household) }
  let(:bob) { User.create!(name: "Bob", email: "bob@example.com", password: "choremate-demo", household: household) }

  before { travel_to Time.zone.local(2027, 1, 5, 12) } # a Tuesday

  def chore(days, every: 1, due: Date.new(2027, 1, 5))
    Chore.new(household: household, name: "Trash", schedule_type: "scheduled", period: "week", repeat_every: every, weekdays: days, next_due_on: due)
  end

  def days_of(dates)
    dates.map { |date| date.strftime("%b %-d") }
  end

  it "comes round on each chosen day" do
    expect(days_of(chore([2, 5]).due_dates(Date.new(2027, 1, 19)))).to eq(["Jan 5", "Jan 8", "Jan 12", "Jan 15", "Jan 19"])
    expect(days_of(chore([0, 6], due: Date.new(2027, 1, 9)).due_dates(Date.new(2027, 1, 17)))).to eq(["Jan 9", "Jan 10", "Jan 16", "Jan 17"])
  end

  it "skips weeks in between, but not the other days of its own week" do
    expect(days_of(chore([2, 5], every: 2).due_dates(Date.new(2027, 2, 2)))).to eq(["Jan 5", "Jan 8", "Jan 19", "Jan 22", "Feb 2"])
  end

  it "passes the turn on each time, and skips days already gone when it was late" do
    alice && bob
    trash = chore([1, 2, 5], due: Date.new(2027, 1, 1))
    trash.update!(current_assignee: alice)
    trash.mark_done(alice)
    expect(trash).to have_attributes(next_due_on: Date.new(2027, 1, 8), current_assignee: bob)
  end

  it "says it in words" do
    expect(chore([0]).frequency_in_words).to eq("Every Sunday")
    expect(chore([5, 1, 3]).frequency_in_words).to eq("Every Mon, Wed, and Fri")
    expect(chore([2], every: 2).frequency_in_words).to eq("Every 2 weeks on Tuesday")
    expect(chore((0..6).to_a).frequency_in_words).to eq("Every day")
    expect(chore([]).frequency_in_words).to eq("Every week")
  end
end
