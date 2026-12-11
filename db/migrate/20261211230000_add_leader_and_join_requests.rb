class AddLeaderAndJoinRequests < ActiveRecord::Migration[8.0]
  def up
    # The roommate in charge of the household: they accept and remove roommates.
    add_column(:households, :leader_id, :integer)

    # A household this user has asked to join, waiting for its leader to accept.
    add_column(:users, :requested_household_id, :integer)

    # Households that already exist: make the roommate who joined first the leader.
    execute(<<~SQL)
      UPDATE households
      SET leader_id = (SELECT MIN(users.id) FROM users WHERE users.household_id = households.id)
    SQL
  end

  def down
    remove_column(:users, :requested_household_id)
    remove_column(:households, :leader_id)
  end
end
