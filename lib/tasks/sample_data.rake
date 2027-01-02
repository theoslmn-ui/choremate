desc "Fill the database tables with some sample data"
task({ sample_data: :environment }) do
  # This deletes everyone's real accounts and chores, so never run it on the live site...
  if !Rails.env.local?
    abort("sample_data deletes everything in the database, so it only runs in development and test.")
  end

  # ...or from here while connected to the live site's database.
  ActiveRecord::Tasks::DatabaseTasks.check_protected_environments!(Rails.env)

  srand(42)

  puts "Sample data task running"

  # Start from a clean slate: tables that point at other tables go first.
  Completion.destroy_all
  ChoreStep.destroy_all
  Chore.destroy_all
  User.destroy_all
  Household.destroy_all

  # Households
  # Two households, so you can check that one can't see the other's chores.

  maple = Household.new
  maple.name = "Maple St Apartment"
  maple.invite_code = "MAPLE1"
  maple.save

  oak = Household.new
  oak.name = "Oak Ave House"
  oak.invite_code = "OAK234"
  oak.save

  puts "There are now #{Household.count} rows in the households table."

  # Users
  # Everyone's password is "choremate-demo", so you can sign in as any of them.

  roommates = [
    { name: "Alice", household: maple },
    { name: "Bob", household: maple },
    { name: "Carol", household: maple },
    { name: "Dave", household: maple },
    { name: "Eve", household: oak },
    { name: "Frank", household: oak }
  ]

  roommates.each do |roommate|
    user = User.new
    user.name = roommate.fetch(:name)
    user.email = "#{roommate.fetch(:name).downcase}@example.com"
    user.password = "choremate-demo"
    user.household_id = roommate.fetch(:household).id
    user.save
  end

  puts "There are now #{User.count} rows in the users table."

  alice = User.find_by(email: "alice@example.com")
  bob = User.find_by(email: "bob@example.com")
  carol = User.find_by(email: "carol@example.com")
  dave = User.find_by(email: "dave@example.com")
  eve = User.find_by(email: "eve@example.com")
  frank = User.find_by(email: "frank@example.com")

  # Whoever set up each household is its leader.
  maple.leader_id = alice.id
  maple.save
  oak.leader_id = eve.id
  oak.save

  # Gina has entered Maple St's invite code and is waiting for Alice to accept her.
  gina = User.new
  gina.name = "Gina"
  gina.email = "gina@example.com"
  gina.password = "choremate-demo"
  gina.requested_household_id = maple.id
  gina.save

  puts "There are now #{User.count} rows in the users table (Gina is waiting to join)."

  # Alice is away this week, so the rotation should skip her.
  alice.away_from = Date.current - 2.days
  alice.away_until = Date.current + 5.days
  alice.save

  # Chores
  # Written by hand so every case shows up on the home page:
  # overdue, due today, due soon, later, urgent, and when needed (both needed and not).

  chores = [
    {
      household: maple, name: "Clean the bathroom", schedule_type: "scheduled",
      repeat_every: 1, period: "week", next_due_on: Date.current - 1.day, assignee: dave,
      remind_days_before: 2, overdue_remind_every_days: 1,
      description: "Toilet, sink, mirror and floor. Products are under the sink.",
      steps: ["Scrub the toilet", "Wipe the sink and mirror", "Empty the bin", "Mop the floor"]
    },
    {
      household: maple, name: "Wash the dishes", schedule_type: "scheduled",
      repeat_every: 1, period: "day", next_due_on: Date.current, assignee: carol,
      description: "Everything in the sink, then wipe the counters.",
      steps: ["Wash and dry", "Put everything away", "Wipe the counters"]
    },
    {
      household: maple, name: "Vacuum the living room", schedule_type: "scheduled",
      repeat_every: 3, period: "day", next_due_on: Date.current + 1.day, assignee: bob,
      description: "Move the coffee table and get under the couch.",
      steps: ["Move the coffee table", "Vacuum", "Empty the vacuum"]
    },
    {
      household: maple, name: "Water the plants", schedule_type: "scheduled",
      repeat_every: 1, period: "week", next_due_on: Date.current + 4.days, assignee: bob,
      remind_days_before: nil, overdue_remind_every_days: nil,
      description: "The fern by the window needs the most water.",
      steps: []
    },
    {
      household: maple, name: "Take out the trash", schedule_type: "as_needed",
      assignee: carol, needed_by: bob, flagged_by: bob,
      description: "Bins go out to the alley. Put a new bag in.",
      steps: ["Tie up the bag", "Take it to the alley bin", "Put in a new bag"]
    },
    {
      household: maple, name: "Restock toilet paper", schedule_type: "as_needed",
      assignee: dave,
      description: "The spare rolls are in the hall closet.",
      steps: []
    },
    {
      household: oak, name: "Mow the lawn", schedule_type: "scheduled",
      repeat_every: 1, period: "week", next_due_on: Date.current + 3.days, assignee: eve,
      description: "Front and back yard.",
      steps: ["Front yard", "Back yard", "Sweep the path"]
    },
    {
      household: oak, name: "Clean out the fridge", schedule_type: "scheduled",
      repeat_every: 1, period: "month", next_due_on: Date.current + 12.days, assignee: frank,
      description: "Throw out anything expired and wipe the shelves.",
      steps: []
    }
  ]

  chores.each do |details|
    chore = Chore.new
    chore.household_id = details.fetch(:household).id
    chore.name = details.fetch(:name)
    chore.description = details.fetch(:description)
    chore.schedule_type = details.fetch(:schedule_type)
    chore.repeat_every = details[:repeat_every]
    if details.key?(:remind_days_before)
      chore.remind_days_before = details[:remind_days_before]
      chore.overdue_remind_every_days = details[:overdue_remind_every_days]
    end
    chore.period = details[:period]
    chore.next_due_on = details[:next_due_on]
    chore.current_assignee_id = details.fetch(:assignee).id
    if details[:flagged_by].present?
      chore.flagged_by_id = details.fetch(:flagged_by).id
      chore.flagged_at = 2.hours.ago
    end
    if details[:needed_by].present?
      chore.needed_by_id = details.fetch(:needed_by).id
      chore.needed_at = 3.hours.ago
    end
    chore.save

    details.fetch(:steps).each_with_index do |title, index|
      step = ChoreStep.new
      step.chore_id = chore.id
      step.position = index + 1
      step.title = title
      step.checked = false
      step.save
    end
  end

  puts "There are now #{Chore.count} rows in the chores table."
  puts "There are now #{ChoreStep.count} rows in the chore_steps table."

  # Dave has started the bathroom: the first two steps are ticked.
  bathroom = Chore.find_by(name: "Clean the bathroom")
  bathroom.chore_steps.order(:position).limit(2).each do |step|
    step.checked = true
    step.save
  end

  # Completions
  # A few weeks of history for each scheduled chore, taking turns in order.

  Chore.where(schedule_type: "scheduled").order(:id).each do |chore|
    members = chore.household.users.order(:id).to_a
    # How far apart past completions were: one repeat of the chore.
    gap = chore.one_repeat_after(Date.current) - Date.current
    gap = gap.days

    6.times do |i|
      completion = Completion.new
      completion.chore_id = chore.id
      completion.user_id = members[i % members.length].id
      completion.completed_at = (gap * (i + 1)).ago.change(hour: rand(9..21), min: rand(0..59))
      completion.turn_user_id = completion.user_id
      # The oldest ones were a day late.
      completion.due_on = i < 4 ? completion.completed_at.to_date : completion.completed_at.to_date - 1
      completion.save
    end
  end

  # Trash has been taken out a few times too.
  trash = Chore.find_by(name: "Take out the trash")
  [alice, bob, dave, carol].each_with_index do |user, i|
    completion = Completion.new
    completion.chore_id = trash.id
    completion.user_id = user.id
    completion.completed_at = (i * 4 + 2).days.ago
    completion.save
  end

  puts "There are now #{Completion.count} rows in the completions table."

  puts "Done! Sign in as alice@example.com (or bob, carol, dave, eve, frank) with password choremate-demo."
end
