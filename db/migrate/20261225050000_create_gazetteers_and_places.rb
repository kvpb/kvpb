# The map: the files its places are read from, the places, and the photographs of the gallery that were taken there
class CreateGazetteersAndPlaces < ActiveRecord::Migration[ 8.1 ]
  def change
    create_table :gazetteers do |t|
      t.string :file_name, null: false
      t.string :sha256, null: false
      # how many lines, shapes and places without a position there were in the file, which the map doesn't show
      t.json :left_out, null: false, default: {}
      # when the file came in, and the time zone it came from; when its places come out; when a later version of it took its place
      t.string :zone, null: false
      t.datetime :received_at, null: false
      t.datetime :published_at
      t.datetime :replaced_at
      t.timestamps
    end
    add_index :gazetteers, :file_name, unique: true

    create_table :places do |t|
      # where it comes from: a file, and which one, the gallery, or Karl's hand
      t.string :origin, null: false, default: "file"
      t.references :gazetteer, foreign_key: true
      # what the place is linked by: the same in every version of a file
      t.string :identifier, null: false
      t.string :name, null: false
      t.string :kind
      # none for a place of the gallery's as long as nobody has told where it is
      t.float :latitude
      t.float :longitude
      # the first and the last day; a whole month or a whole year stand for a date that tells no more
      t.date :starts_on
      t.date :ends_on
      t.text :description
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_index :places, :identifier
    add_index :places, :ends_on

    # a photograph, and the place it was taken at, by the words the gallery had for it then
    create_table :sightings do |t|
      t.references :photo, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.references :place, null: false, foreign_key: true
      t.string :words
      t.timestamps
    end
  end
end
