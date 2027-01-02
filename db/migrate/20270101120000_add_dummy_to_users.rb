class AddDummyToUsers < ActiveRecord::Migration[8.0]
  def change
    # A made-up roommate that a leader generated. Nobody can sign in as one.
    add_column(:users, :dummy, :boolean, :default => false, :null => false)
  end
end
