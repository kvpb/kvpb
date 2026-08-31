# "Manually set as the featured piece of the album Cévennes 2018 this picture": the photograph of the moulins de la Foux (IMG_0553.JPG, 3 August 2018) is first on the podium of the album titled "Cévennes 2018", the middle one
# of its Cover Flow — found by the name of its file, in that album
class PlaceAPhotographFirstOnThePodiumOfCevennes2018 < ActiveRecord::Migration[ 8.1 ]
  def up
    execute <<~SQL
      UPDATE photos SET podium_place = 1
      WHERE album_id IN ( SELECT id FROM albums WHERE title = 'Cévennes 2018' )
      AND id IN (
        SELECT active_storage_attachments.record_id FROM active_storage_attachments
        JOIN active_storage_blobs ON active_storage_blobs.id = active_storage_attachments.blob_id
        WHERE active_storage_attachments.record_type = 'Photo' AND active_storage_attachments.name = 'image'
        AND active_storage_blobs.filename = 'IMG_0553.JPG'
      )
    SQL
  end

  def down
  end
end
