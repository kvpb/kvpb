require "test_helper"

class PhotoTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  test "refresh_from_exif! reads every field off the image's own EXIF" do
    photo = create_photo!( "sample_full_exif.jpg" )

    photo.refresh_from_exif!

    # assert_equal Time.zone.parse( "2024-05-10 09:15:00 +0200" ), photo.taken_at
    # what the camera's own clock showed, as a time of the machine's zone, which is how it is read: Paris here, UTC on the server and on GitHub
    assert_equal Time.local( 2024, 5, 10, 9, 15 ), photo.taken_at
    assert_equal "Karl Bertin", photo.author
    assert_equal "Canon EOS R5", photo.camera
    assert_equal "RF 24-70mm F2.8", photo.lens
    assert_in_delta 48.8566, photo.latitude, 0.001
    assert_in_delta 2.3522, photo.longitude, 0.001
  end

  test "refresh_from_exif! leaves fields blank when there's nothing to read" do
    photo = create_photo!( "sample.jpg" )

    photo.refresh_from_exif!

    assert_nil photo.taken_at
    assert_nil photo.author
    assert_nil photo.camera
    assert_nil photo.lens
    assert_nil photo.latitude
  end

  test "refresh_from_exif! never touches a field that's been manually overridden" do
    photo = create_photo!( "sample_full_exif.jpg" )
    photo.update!( author: "Someone Else", author_overridden: true )

    photo.refresh_from_exif!

    assert_equal "Someone Else", photo.author
    assert_equal "Canon EOS R5", photo.camera
  end

  test "apply_manual_fields! stores a submitted value and flags it overridden" do
    photo = create_photo!( "sample.jpg" )

    photo.apply_manual_fields!( author: "Someone Else" )

    assert_equal "Someone Else", photo.author
    assert photo.author_overridden?
  end

  test "apply_manual_fields! clears the override and re-reads EXIF when a field is submitted blank" do
    photo = create_photo!( "sample_full_exif.jpg" )
    photo.apply_manual_fields!( camera: "A Different Camera" )
    assert photo.camera_overridden?

    photo.apply_manual_fields!( camera: "" )

    assert_not photo.camera_overridden?
    assert_equal "Canon EOS R5", photo.camera
  end

  test "a place taken off by hand is gone when the file tells none" do
    photo = create_photo!( "sample.jpg" )
    photo.apply_manual_fields!( place: "Paris, France" )

    photo.apply_manual_fields!( place: "" )

    assert_not photo.place_overridden?
    assert_nil photo.reload.place
  end

  test "refresh_from_exif! enqueues geocoding once, only when GPS is present and place isn't overridden" do
    photo = create_photo!( "sample_full_exif.jpg" )

    assert_enqueued_with( job: PhotoGeocodeJob, args: [ photo.id ] ) do
      photo.refresh_from_exif!
    end
  end

  test "refresh_from_exif! doesn't enqueue geocoding once place has been manually overridden" do
    photo = create_photo!( "sample_full_exif.jpg" )
    photo.update!( place: "Somewhere Else", place_overridden: true )

    assert_no_enqueued_jobs( only: PhotoGeocodeJob ) do
      photo.refresh_from_exif!
    end
  end

  test "record_dwell! adds the given seconds to the running total" do
    photo = create_photo!( "sample.jpg" )

    photo.record_dwell!( 4.5 )
    photo.record_dwell!( 2 )

    assert_equal 6.5, photo.reload.dwell_seconds.to_f
  end

  test "record_dwell! logs its own clamped seconds as an anonymous event" do
    photo = create_photo!( "sample.jpg" )

    photo.record_dwell!( 100_000 )

    assert_equal 1, photo.dwell_events.count
    assert_equal 300, photo.dwell_events.last.seconds.to_f
  end

  test "record_dwell! clamps a negative value to zero" do
    photo = create_photo!( "sample.jpg" )

    photo.record_dwell!( -10 )

    assert_equal 0, photo.reload.dwell_seconds.to_f
  end

  test "record_dwell! clamps an implausibly large value" do
    photo = create_photo!( "sample.jpg" )

    photo.record_dwell!( 100_000 )

    assert_equal 300, photo.reload.dwell_seconds.to_f
  end

  test "a picture is shown as the JPEG made of it, with the notice of copyright at its bottom right, the original left just as it came" do
    white = flat_picture( 1600, 1200, "white" )
    photo = create_photo_from!( white, filename: "white.png" )

    shown = photo.web_image.processed
    served = downloaded( shown )

    assert_equal "image/jpeg", shown.image.blob.content_type
    assert_equal [ 1600, 1200 ], dimensions_of( served.path )
    _, box_height, left, top = changed_box( white.path, served.path )
    assert_operator left, :>, 800
    assert_operator top, :>, 1140
    assert_operator box_height, :<=, 12
    assert_equal "image/png", photo.image.blob.content_type
    assert_equal File.binread( white.path ), photo.image.download
  end

  test "a JPEG is shown as another JPEG, never as the original, and with none of what the original carries, where it was taken above all" do
    photo = create_photo!( "sample_full_exif.jpg" )

    served = downloaded( photo.web_image.processed )

    assert EXIFR::JPEG.new( file_fixture( "sample_full_exif.jpg" ).to_s ).exif?
    assert_not EXIFR::JPEG.new( served.path ).exif?
    assert_not_equal photo.image.blob, photo.web_image.processed.image.blob
    assert_equal File.binread( file_fixture( "sample_full_exif.jpg" ) ), photo.image.download
  end

  test "a picture is shown no larger than 3200 on its longest side, and is never enlarged" do
    wide = flat_picture( 4000, 1000, "white" )
    small = flat_picture( 800, 600, "white" )
    wide_photo = create_photo_from!( wide, filename: "wide.png" )
    small_photo = create_photo_from!( small, filename: "small.png" )

    assert_equal [ 3200, 800 ], dimensions_of( downloaded( wide_photo.web_image.processed ).path )
    assert_equal [ 800, 600 ], dimensions_of( downloaded( small_photo.web_image.processed ).path )
  end

  test "the make of a camera is written as a name is: a phone that says samsung is a Samsung" do
    exif = Struct.new( :make, :model )
    photo = Photo.new

    assert_equal "Samsung SM-G998B", photo.send( :camera_from, exif.new( "samsung", "SM-G998B" ) )
    assert_equal "Canon EOS R5", photo.send( :camera_from, exif.new( "Canon", "EOS R5" ) )
    assert_equal "SM-G998B", photo.send( :camera_from, exif.new( nil, "SM-G998B" ) )
    assert_nil photo.send( :camera_from, exif.new( nil, nil ) )
  end

  test "a JPEG wider than ImageMagick will open is still shown, decoded at a fraction of its size" do
    wide = flat_picture( 17000, 100, "white", type: "jpg" )
    ENV[ "MAGICK_WIDTH_LIMIT" ] = "16000"

    photo = create_photo_from!( wide, filename: "wide.jpg", content_type: "image/jpeg" )

    assert_equal [ 3200, 19 ], dimensions_of( downloaded( photo.web_image.processed ).path )
  ensure
    ENV.delete( "MAGICK_WIDTH_LIMIT" )
  end

  test "its thumbnail is the middle of the picture cut square, 640 on a side, with the notice of copyright on it too" do
    wide = flat_picture( 1600, 900, "white" )
    photo = create_photo_from!( wide, filename: "wide.png" )

    served = downloaded( photo.thumbnail.processed )
    flat = flat_picture( 640, 640, "white" )

    assert_equal [ 640, 640 ], dimensions_of( served.path )
    _, _, left, top = changed_box( flat.path, served.path )
    assert_operator left, :>, 320
    assert_operator top, :>, 600
  end

  test "its thumbnail carries the notice when it is in colour too, and not only in black and white" do
    photo = create_photo!( "sample.jpg" )

    served = downloaded( photo.thumbnail.processed )
    bare = downloaded( photo.image.variant( resize_to_fill: [ 640, 640 ], format: :jpg ).processed )

    _, _, left, top = changed_box( bare.path, served.path )
    assert_operator left, :>, 320
    assert_operator top, :>, 600
  end

  test "web_size is worked out from what is known of the original, and is nothing when nothing is" do
    photo = create_photo!( "sample.jpg" )
    photo.image.blob.update!( metadata: { "width" => 6000, "height" => 4000 } )
    assert_equal [ 3200, 2133 ], photo.web_size

    photo.image.blob.update!( metadata: { "width" => 800, "height" => 600 } )
    assert_equal [ 800, 600 ], photo.web_size

    photo.image.blob.update!( metadata: {} )
    assert_nil photo.web_size
    assert_nil Photo.new.web_size
  end

  test "a HEIC is shown as the JPEG made of it, the original left just as it came" do
    skip "ImageMagick can't read a HEIC on this machine" unless heic_readable?
    heic = create_photo!( "sample_full_exif.heic", content_type: "image/heic" )

    shown = heic.web_image.processed.image.blob

    assert_equal "image/jpeg", shown.content_type
    assert_equal "image/heic", heic.image.blob.content_type
    assert_equal "sample_full_exif.heic", heic.image.filename.to_s
    assert_equal File.binread( file_fixture( "sample_full_exif.heic" ) ), heic.image.download
  end

  test "refresh_from_exif! reads a HEIC through the JPEG made of it, and gets what the JPEG itself carries" do
    skip "ImageMagick can't read a HEIC on this machine" unless heic_readable?
    photo = create_photo!( "sample_full_exif.heic", content_type: "image/heic" )

    photo.refresh_from_exif!

    # assert_equal Time.zone.parse( "2024-05-10 09:15:00 +0200" ), photo.taken_at
    assert_equal Time.local( 2024, 5, 10, 9, 15 ), photo.taken_at
    assert_equal "Karl Bertin", photo.author
    assert_equal "Canon EOS R5", photo.camera
    assert_equal "RF 24-70mm F2.8", photo.lens
  end

  test "a RAW is shown as the JPEG made of the TIFF developed from it, and is the same RAW afterwards, byte for byte" do
    skip "ImageMagick can't read a TIFF on this machine" unless heic_readable?
    photo = create_photo!( "sample.jpg", filename: "IMG_0001.NEF", content_type: "image/x-raw-nikon", identify: false )
    developed = []
    sample = file_fixture( "sample.jpg" ).to_s
    stand_in = lambda do |raw_path|
      developed << raw_path
      tiff = "#{ raw_path }.tiff"
      MiniMagick::Image.open( sample ).tap { |picture| picture.format( "tiff" ) }.write( tiff )
      tiff
    end

    replacing( RawDeveloper, :develop, stand_in ) do
      assert photo.image.variable?
      shown = photo.web_image.processed.image.blob

      assert_equal "image/jpeg", shown.content_type
    end

    assert_equal 1, developed.size
    assert_match( /\.NEF\z/i, developed.first )
    assert_equal "image/x-raw-nikon", photo.image.blob.content_type
    assert_equal File.binread( file_fixture( "sample.jpg" ) ), photo.image.download
  end

  test "refresh_from_exif! reads a RAW from the RAW itself, since the picture developed from it carries nothing" do
    skip "exiftool isn't installed on this machine" unless system( "exiftool", "-ver", out: File::NULL, err: File::NULL )
    photo = create_photo!( "sample_full_exif.heic", filename: "IMG_0002.CR3", content_type: "image/x-canon-cr3", identify: false )

    photo.refresh_from_exif!

    assert_equal Time.local( 2024, 5, 10, 9, 15, 0 ), photo.taken_at
    assert_equal "Canon EOS R5", photo.camera
    assert_equal "RF 24-70mm F2.8", photo.lens
    assert_equal "Karl Bertin", photo.author
  end

  test "featured is the photographs marked so, whatever album they are in, and no others" do
    album = Album.create!( title: "Mixed" )
    plain = album.photos.create!( position: 1 )
    kept = album.photos.create!( position: 2, featured: true )
    alone = Album.create!( title: "Alone" ).photos.create!( position: 1, featured: true )

    assert_equal [ kept, alone ].sort_by( &:id ), Photo.featured.order( :id ).to_a
    assert_not plain.featured?
  end

  test "place_on_podium! takes a place from the photograph that had it, and blank gives it back to the automatic order" do
    album = Album.create!( title: "Podium" )
    first = album.photos.create!( position: 1 )
    second = album.photos.create!( position: 2 )

    first.place_on_podium!( 1 )
    second.place_on_podium!( "1" )

    assert_nil first.reload.podium_place
    assert_equal 1, second.reload.podium_place

    second.place_on_podium!( "" )

    assert_nil second.reload.podium_place
  end

  test "a place on the podium is one of the five, and one photograph's only within its album" do
    album = Album.create!( title: "Podium" )
    other = Album.create!( title: "Other" )
    photo = album.photos.create!( position: 1 )

    assert_not photo.update( podium_place: 0 )
    assert_not photo.update( podium_place: 6 )
    assert photo.update( podium_place: 5 )
    assert other.photos.create!( position: 1, podium_place: 5 )
    assert_not album.photos.build( position: 2, podium_place: 5 ).valid?
  end

  test "a photograph's title is stripped, and blank is none" do
    photo = Album.create!( title: "Titles" ).photos.create!( position: 1, title: "  Hold my camera " )

    assert_equal "Hold my camera", photo.title

    photo.update!( title: "   " )

    assert_nil photo.title
  end

  private
    # minitest 6 no longer ships stub: an object's method is swapped for the length of the block, then put back
    def replacing( object, name, with )
      original = object.method( name )
      object.define_singleton_method( name, &with )
      yield
    ensure
      object.define_singleton_method( name, original )
    end

    def create_photo!( fixture_filename, content_type: "image/jpeg", filename: fixture_filename, identify: true )
      album = Album.create!( title: "Test Album" )
      photo = album.photos.create!( position: 1 )
      photo.image.attach( io: File.open( file_fixture( fixture_filename ) ), filename: filename, content_type: content_type, identify: identify )
      photo
    end
    # def create_photo!( fixture_filename )
    #   album = Album.create!( title: "Test Album" )
    #   photo = album.photos.create!( position: 1 )
    #   photo.image.attach( io: File.open( file_fixture( fixture_filename ) ), filename: fixture_filename, content_type: "image/jpeg" )
    #   photo
    # end

    # The same, from a picture made to order rather than from a fixture
    def create_photo_from!( file, filename:, content_type: "image/png" )
      album = Album.create!( title: "Test Album" )
      photo = album.photos.create!( position: 1 )
      photo.image.attach( io: File.open( file.path ), filename: filename, content_type: content_type )
      photo
    end

    def heic_readable?
      require "mini_magick"
      MiniMagick::Image.open( file_fixture( "sample_full_exif.heic" ).to_s ).valid?
    rescue StandardError
      false
    end
end

#	photo_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
