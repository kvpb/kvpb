# A photograph can be put by hand on the podium of its album — the five a Cover Flow shows: the first in the middle, the second to its left, the third to its right, the fourth and the fifth behind them. Nothing set,
# the places go to the photographs visitors have looked at longest. One place is one photograph's within an album
class AddPodiumPlaceToPhotos < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :photos, :podium_place, :integer
    add_index :photos, [ :album_id, :podium_place ], unique: true, where: "podium_place IS NOT NULL", name: "index_photos_on_album_id_and_podium_place"
  end
end
