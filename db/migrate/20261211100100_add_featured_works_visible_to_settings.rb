class AddFeaturedWorksVisibleToSettings < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :settings, :featured_works_visible, :boolean, default: false, null: false
  end
end
