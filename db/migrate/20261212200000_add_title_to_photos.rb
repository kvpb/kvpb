# A title is a photograph's own, not an album's: an album is made and unmade as its pictures come and go, and what it was called went with it. Optional; shown under the photograph wherever it is shown by itself
class AddTitleToPhotos < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :photos, :title, :string
  end
end
