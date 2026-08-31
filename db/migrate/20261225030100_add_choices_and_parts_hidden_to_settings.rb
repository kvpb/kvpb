# Which of the ways of doing one thing, all of them built, visitors get (Setting::CHOICES), and which parts of the site the menu doesn't show
class AddChoicesAndPartsHiddenToSettings < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :settings, :choices, :json, null: false, default: {}
    add_column :settings, :parts_hidden, :json, null: false, default: []
  end
end
