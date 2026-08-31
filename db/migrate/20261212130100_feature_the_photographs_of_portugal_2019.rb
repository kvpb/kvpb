# The three photographs of the album "Portugal 2019" were each a featured work, as albums of one, before Karl put them into an album of their own, which took
# them off the featured works with it: featuring was an album's then. It is a photograph's now, and they are put back — found by the names of their files, in that album
class FeatureThePhotographsOfPortugal2019 < ActiveRecord::Migration[ 8.1 ]
  FILES = %w[ IMG_2401.JPG IMG_E2745.JPG IMG_E2615.JPG ]

  def up
    execute <<~SQL
      UPDATE photos SET featured = 1
      WHERE album_id IN ( SELECT id FROM albums WHERE title = 'Portugal 2019' )
      AND id IN (
        SELECT active_storage_attachments.record_id FROM active_storage_attachments
        JOIN active_storage_blobs ON active_storage_blobs.id = active_storage_attachments.blob_id
        WHERE active_storage_attachments.record_type = 'Photo' AND active_storage_attachments.name = 'image'
        AND active_storage_blobs.filename IN ( #{ FILES.map { |file| connection.quote( file ) }.join( ", " ) } )
      )
    SQL
  end

  def down
  end
end
