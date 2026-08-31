# Featuring is a photograph's, not an album's: each photograph of an album that was a featured work becomes one, and the album stops carrying the mark. An album of
# one is no more than its photograph, so the featured works look as they did; an album of several, were there one, would now be each of its photographs
class MoveFeaturingFromAlbumsToPhotographs < ActiveRecord::Migration[ 8.1 ]
  def up
    add_column :photos, :featured, :boolean, default: false, null: false
    execute "UPDATE photos SET featured = 1 WHERE album_id IN ( SELECT id FROM albums WHERE featured = 1 )"
    remove_column :albums, :featured
  end

  def down
    add_column :albums, :featured, :boolean, default: false, null: false
    execute "UPDATE albums SET featured = 1 WHERE id IN ( SELECT album_id FROM photos WHERE featured = 1 )"
    remove_column :photos, :featured
  end
end
