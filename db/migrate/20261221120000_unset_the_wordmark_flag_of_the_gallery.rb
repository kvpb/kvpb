# Karl, 2026-12-21: "Un-set a flag: clicking the word mark must bring back to the root of the website." The word mark led back to the front of the gallery, in the gallery alone, from the back end's list of the parts that have it
# (settings.wordmark_stays_in, the gallery's to begin with): no part has it to begin with now, and the gallery is taken out of the list that is kept, whatever else has been ticked since being left as it is. The back end can set any part again
class UnsetTheWordmarkFlagOfTheGallery < ActiveRecord::Migration[ 8.1 ]
  class SettingRow < ActiveRecord::Base
    self.table_name = "settings"
  end

  def up
    change_column_default :settings, :wordmark_stays_in, from: [ "gallery" ], to: []
    SettingRow.reset_column_information
    SettingRow.find_each { |row| row.update_columns( wordmark_stays_in: Array( row.wordmark_stays_in ) - [ "gallery" ] ) }
  end

  def down
    change_column_default :settings, :wordmark_stays_in, from: [], to: [ "gallery" ]
  end
end
