# The files of the journal, as they were read: an article may have one for each language, and as many again as it was updated
class CreateEditions < ActiveRecord::Migration[ 8.1 ]
  def change
    create_table :editions do |t|
      t.references :article, null: false, foreign_key: true
      t.string :file_name, null: false
      t.string :sha256, null: false
      t.string :language, null: false
      t.string :kind, null: false
      t.string :headline
      t.string :subheadline
      t.string :author
      t.text :correction
      t.text :body
      t.text :patch
      # where each piece of information was found: in the file, in its name, among its dates, or nowhere
      t.json :found, null: false, default: {}
      # the article's own date, and the day it is there, where it was written; when the file came in, and the time zone it came from; when what it holds comes out; when another file took its place
      t.datetime :dated_at, null: false
      t.date :dated_on, null: false
      t.string :zone, null: false
      t.datetime :received_at, null: false
      t.datetime :published_at
      t.datetime :replaced_at
      t.timestamps
    end
    add_index :editions, :file_name, unique: true
    add_index :editions, :sha256
    add_index :editions, :published_at
    # the day of the oldest of its files, for the years of the journal
    add_column :articles, :published_on, :date
  end
end
