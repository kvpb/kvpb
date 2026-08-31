# Karl, 2026-12-26: "The background announcement text is displayed on the map part of the web app." No part had the running announcements behind it to begin with (settings.announcements_in): the map has them now, and is added to the list that is kept, whatever else has been ticked since being left as it is.
# The back end can take them away again
class SetTheAnnouncementFlagOfTheMap < ActiveRecord::Migration[ 8.1 ]
  class SettingRow < ActiveRecord::Base
    self.table_name = "settings"
  end

  def up
    change_column_default :settings, :announcements_in, from: [], to: [ "map" ]
    SettingRow.reset_column_information
    SettingRow.find_each { |row| row.update_columns( announcements_in: Array( row.announcements_in ) | [ "map" ] ) }
  end

  def down
    change_column_default :settings, :announcements_in, from: [ "map" ], to: []
  end
end
