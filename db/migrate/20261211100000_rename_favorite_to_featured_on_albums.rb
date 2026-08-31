class RenameFavoriteToFeaturedOnAlbums < ActiveRecord::Migration[ 8.1 ]
  def change
    rename_column :albums, :favorite, :featured
  end
end
