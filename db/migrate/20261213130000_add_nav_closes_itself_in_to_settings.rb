# The parts of the site where the navigation's drawer closes by itself, once its header has left the window, instead of only by hand, with Escape, set from the back end: a list of their names, a JSON column, which, unlike a serialized one, keeps an empty list as an empty list and not as nothing. Every part of the site that has a front of its own is set so to begin with, and the part about Karl, the front of the site, is not
class AddNavClosesItselfInToSettings < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :settings, :nav_closes_itself_in, :json, default: [ "journal", "gallery", "records", "videos", "code", "map" ], null: false
  end
end
