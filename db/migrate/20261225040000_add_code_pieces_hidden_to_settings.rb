# Which pieces of the code part's pages aren't shown, each to be taken out by itself (Setting::CODE_PIECES)
class AddCodePiecesHiddenToSettings < ActiveRecord::Migration[ 8.1 ]
  def change
    add_column :settings, :code_pieces_hidden, :json, null: false, default: []
  end
end
