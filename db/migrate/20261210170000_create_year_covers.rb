class CreateYearCovers < ActiveRecord::Migration[ 8.1 ]
  def change
    create_table :year_covers do |t|
      t.integer :year
      t.references :photo, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :year_covers, :year, unique: true
  end
end
