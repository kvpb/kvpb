class AddYearMapToAlbums < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :albums, :map_listed, :boolean, default: false, null: false
    add_column :albums, :map_title, :string
    add_reference :albums, :map_photo, foreign_key: { to_table: :photos, on_delete: :nullify }
  end
end
