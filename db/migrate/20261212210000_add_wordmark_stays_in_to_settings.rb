# The parts of the site where the word mark leads back to the part itself instead of to the front of the site, set from the back end: a list of their names, a JSON column, which, unlike a serialized one, keeps an empty list as an empty list and not as nothing. The gallery is the one set so to begin with
class AddWordmarkStaysInToSettings < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :settings, :wordmark_stays_in, :json, default: [ "gallery" ], null: false
  end
end
