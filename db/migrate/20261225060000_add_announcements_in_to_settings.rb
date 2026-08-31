# Which parts of the site have the running announcements behind them (Setting::ANNOUNCEMENT_PARTS)
class AddAnnouncementsInToSettings < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :settings, :announcements_in, :json, null: false, default: []
  end
end
