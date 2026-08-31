# "I'm naming this photo 'coffee nebula'": the colourful photograph of 22 July 2026 — 20260722_091954.jpg, the second of the two in the album of that day, and a featured work — found by the name of its file and its day
class NameAPhotographCoffeeNebula < ActiveRecord::Migration[ 8.1 ]
  def up
    ids = connection.select_values( <<~SQL )
      SELECT photos.id FROM photos
      JOIN active_storage_attachments ON active_storage_attachments.record_type = 'Photo' AND active_storage_attachments.record_id = photos.id AND active_storage_attachments.name = 'image'
      JOIN active_storage_blobs ON active_storage_blobs.id = active_storage_attachments.blob_id
      WHERE active_storage_blobs.filename = '20260722_091954.jpg' AND date( photos.taken_at ) = '2026-07-22'
    SQL
    execute( "UPDATE photos SET title = 'coffee nebula' WHERE id = #{ ids.first.to_i }" ) if ids.size == 1
  end

  def down
  end
end
