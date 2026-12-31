class AddGoogleSignInToUsers < ActiveRecord::Migration[8.0]
  def change
    # Google's permanent id for this person. Blank = they haven't connected Google.
    add_column(:users, :google_uid, :string)
    add_index(:users, :google_uid, unique: true)

    # False for people who signed up with Google and never picked a password.
    add_column(:users, :password_set, :boolean, default: true, null: false)
  end
end
