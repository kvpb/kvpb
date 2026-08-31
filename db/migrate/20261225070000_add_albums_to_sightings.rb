# An album is at a place of the map as a whole, and not each of its photographs alone
class AddAlbumsToSightings < ActiveRecord::Migration[ 8.1 ]
  def change
    change_column_null :sightings, :photo_id, true
    add_reference :sightings, :album, foreign_key: { on_delete: :cascade }, index: { unique: true }
  end
end
