# The titles that went with the albums destroyed when their pictures were put together into others — "cat & ears", "Et facta est lux", "Hold my camera" and the rest, Karl's own — are given back to the pictures they were the titles of,
# each found by the name of its file and its day. A picture that has a title already keeps it
class GiveThePhotographsTheirTitlesBack < ActiveRecord::Migration[ 8.1 ]
  TITLES = [
    [ "DSC_1968.JPG", "2018-04-27", "tower cranes" ],
    [ "DSC_1832.JPG", "2018-04-27", "Et facta est lux" ],
    [ "IMG_0454.JPG", "2018-07-27", "Closed now, soon sealed" ],
    [ "IMG_0455.JPG", "2018-07-28", "home-made road sign" ],
    [ "IMG_0456.JPG", "2018-07-29", "Hurry up!" ],
    [ "IMG_0460.JPG", "2018-07-31", "cat & ears" ],
    [ "DSC_3107.JPG", "2018-08-01", "fleurs de lis" ],
    [ "IMG_0553.JPG", "2018-08-03", "southern wilderness" ],
    [ "IMG_0559.JPG", "2018-08-04", "Ave Maria" ],
    [ "IMG_2401.JPG", "2019-08-14", "unsuspected conspicuous" ],
    [ "IMG_E2745.JPG", "2019-08-18", "Hold my camera" ],
    [ "IMG_E2615.JPG", "2019-08-18", "Portuguese waves crash prettier" ],
    [ "20220712_185147.jpg", "2022-07-12", "le chien" ],
    [ "DSC_8074.tiff", "2024-05-22", "resti del passato" ],
    [ "DSC_9516.tiff", "2024-05-26", "papale arcibasilica maggiore arcipretale di San Pietro in Vaticano" ],
    [ "DSC_9496.tiff", "2024-05-26", "papale arcibasilica maggiore arcipretale di San Pietro in Vaticano" ],
    [ "DSC_9934.tiff", "2024-05-27", "prettier in pink" ],
    [ "DSC_9810.jpg", "2024-05-27", "thirst" ],
    [ "20240915_123658.jpg", "2024-09-15", "metal marble" ]
  ]

  def up
    TITLES.each do |file, day, title|
      ids = connection.select_values( <<~SQL )
        SELECT photos.id FROM photos
        JOIN active_storage_attachments ON active_storage_attachments.record_type = 'Photo' AND active_storage_attachments.record_id = photos.id AND active_storage_attachments.name = 'image'
        JOIN active_storage_blobs ON active_storage_blobs.id = active_storage_attachments.blob_id
        WHERE active_storage_blobs.filename = #{ connection.quote( file ) } AND date( photos.taken_at ) = #{ connection.quote( day ) } AND photos.title IS NULL
      SQL
      execute( "UPDATE photos SET title = #{ connection.quote( title ) } WHERE id = #{ ids.first.to_i }" ) if ids.size == 1
    end
  end

  def down
  end
end
