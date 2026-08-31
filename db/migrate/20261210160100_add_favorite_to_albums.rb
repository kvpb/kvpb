class AddFavoriteToAlbums < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :albums, :favorite, :boolean, default: false, null: false
  end
end
