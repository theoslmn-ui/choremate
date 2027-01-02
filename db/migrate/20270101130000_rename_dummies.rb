class RenameDummies < ActiveRecord::Migration[8.0]
  # Dummies used to get names like Alex and Sam, which looked like real people.
  # Call each household's dummies "Dummy 1", "Dummy 2"... in the order they were made.
  def up
    execute(<<~SQL)
      UPDATE users
      SET name = 'Dummy ' || numbered.position
      FROM (
        SELECT id, ROW_NUMBER() OVER (PARTITION BY household_id ORDER BY id) AS position
        FROM users
        WHERE dummy
      ) AS numbered
      WHERE users.id = numbered.id
    SQL
  end

  # The old names aren't kept, and the new ones work with the old code too.
  def down
  end
end
