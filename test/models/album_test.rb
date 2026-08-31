require "test_helper"

class AlbumTest < ActiveSupport::TestCase
  test "assigns an identifier from the title when blank" do
    album = Album.create!( title: "A Trip Somewhere" )
    assert_equal "a-trip-somewhere", album.identifier
  end

  test "is valid without a title, assigning a random identifier instead" do
    album = Album.create!
    assert album.persisted?
    assert_match( /\A[a-z0-9]{8}\z/, album.identifier )
  end

  test "disambiguates identifiers that would otherwise collide" do
    Album.create!( title: "A Trip Somewhere" )
    other = Album.create!( title: "A Trip Somewhere" )
    assert_equal "a-trip-somewhere-2", other.identifier
  end

  test "to_param returns the identifier" do
    album = Album.create!( title: "A Trip Somewhere" )
    assert_equal album.identifier, album.to_param
  end

  test "published? reflects published_at" do
    published = Album.create!( title: "Published", published_at: 1.day.ago )
    draft = Album.create!( title: "Draft" )
    assert published.published?
    assert_not draft.published?
  end

  test "published scope excludes drafts and future-scheduled albums" do
    published = Album.create!( title: "Published", published_at: 1.day.ago )
    draft = Album.create!( title: "Draft" )
    scheduled = Album.create!( title: "Scheduled", published_at: 1.day.from_now )

    assert_includes Album.published, published
    assert_not_includes Album.published, draft
    assert_not_includes Album.published, scheduled
  end

  test "cover defaults to the first photo when no cover photo is attached" do
    album = Album.create!( title: "With Photos" )
    attach_photo!( album, io: StringIO.new( "fake" ), filename: "a.jpg" )

    assert_equal "a.jpg", album.cover.filename.to_s
  end

  test "cover prefers an explicit cover photo over the first photo" do
    album = Album.create!( title: "With Cover" )
    attach_photo!( album, io: StringIO.new( "fake" ), filename: "a.jpg" )
    album.cover_photo.attach( io: StringIO.new( "fake" ), filename: "cover.jpg", content_type: "image/jpeg" )

    assert_equal "cover.jpg", album.cover.filename.to_s
  end

  test "cover is nil when there are no photos at all" do
    album = Album.create!( title: "Empty" )
    assert_nil album.cover
  end

  test "refresh_captured_period! spans from the oldest photo's EXIF date to the most recent" do
    album = Album.create!( title: "With EXIF Photos" )
    attach_photo!( album, io: File.open( file_fixture( "sample_late.jpg" ) ), filename: "late.jpg" )
    attach_photo!( album, io: File.open( file_fixture( "sample_early.jpg" ) ), filename: "early.jpg" )

    album.refresh_captured_period!

    assert_equal Date.new( 2024, 3, 15 ), album.taken_from
    assert_equal Date.new( 2024, 8, 22 ), album.taken_until
  end

  test "refresh_captured_period! ignores photos with no readable EXIF date" do
    album = Album.create!( title: "Mixed Photos" )
    attach_photo!( album, io: File.open( file_fixture( "sample_late.jpg" ) ), filename: "late.jpg" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "no-exif.jpg" )

    album.refresh_captured_period!

    assert_equal Date.new( 2024, 8, 22 ), album.taken_from
    assert_equal Date.new( 2024, 8, 22 ), album.taken_until
  end

  test "refresh_captured_period! leaves the period blank when no photo has a readable date" do
    album = Album.create!( title: "No EXIF" )
    attach_photo!( album, io: StringIO.new( "fake" ), filename: "a.jpg" )

    album.refresh_captured_period!

    assert_nil album.taken_from
    assert_nil album.taken_until
  end

  test "captured_period_label collapses to one date when the first and last shot are the same day" do
    album = Album.create!( title: "One Day", taken_from: Date.new( 2024, 3, 5 ), taken_until: Date.new( 2024, 3, 5 ) )
    assert_equal "March 5, 2024", album.captured_period_label
  end

  test "captured_period_label shows the actual first and last dates within the same month" do
    album = Album.create!( title: "Same Month", taken_from: Date.new( 2024, 3, 5 ), taken_until: Date.new( 2024, 3, 20 ) )
    assert_equal "from March 5, 2024 to March 20, 2024", album.captured_period_label
  end

  test "captured_period_label shows the actual first and last dates across years" do
    album = Album.create!( title: "Across Years", taken_from: Date.new( 2023, 12, 1 ), taken_until: Date.new( 2024, 3, 1 ) )
    assert_equal "from December 1, 2023 to March 1, 2024", album.captured_period_label
  end

  test "captured_period_label is blank when the period isn't set" do
    album = Album.create!( title: "Whenever" )
    assert_nil album.captured_period_label
  end

  test "sequence runs photos and passages down one column, in position order" do
    album = Album.create!( title: "Essay" )
    first = attach_photo!( album, io: StringIO.new( "fake" ), filename: "a.jpg" )
    second = attach_photo!( album, io: StringIO.new( "fake" ), filename: "b.jpg" )
    passage = album.passages.create!( position: 2, body: "Between the two." )

    assert_equal [ first, passage, second ], album.sequence
  end

  test "sequence puts a passage before the photo it shares a position with" do
    album = Album.create!( title: "Essay" )
    photo = attach_photo!( album, io: StringIO.new( "fake" ), filename: "a.jpg" )
    passage = album.passages.create!( position: 1, heading: "6 February 2025, Thursday" )

    assert_equal [ passage, photo ], album.sequence
  end

  test "sequence lands a passage numbered past the last photo at the end, closing the album" do
    album = Album.create!( title: "Essay" )
    photo = attach_photo!( album, io: StringIO.new( "fake" ), filename: "a.jpg" )
    passage = album.passages.create!( position: 99, body: "And that was that." )

    assert_equal [ photo, passage ], album.sequence
  end

  test "in_year is every album whose most recent photograph was taken that year, the first and the last day of it included" do
    january = Album.create!( title: "January", taken_until: Date.new( 2024, 1, 1 ) )
    december = Album.create!( title: "December", taken_until: Date.new( 2024, 12, 31 ) )
    before = Album.create!( title: "Before", taken_until: Date.new( 2023, 12, 31 ) )
    after = Album.create!( title: "After", taken_until: Date.new( 2025, 1, 1 ) )

    assert_equal [ january, december ].sort_by( &:id ), Album.in_year( 2024 ).sort_by( &:id )
    assert_not_includes Album.in_year( 2024 ), before
    assert_not_includes Album.in_year( 2024 ), after
  end

  test "with_no_date is every album with no date at all" do
    dated = Album.create!( title: "Dated", taken_until: Date.new( 2024, 5, 5 ) )
    timeless = Album.create!( title: "Whenever" )

    assert_includes Album.with_no_date, timeless
    assert_not_includes Album.with_no_date, dated
  end

  test "listed_on_map is the albums marked so, and no others, and featuring is a photograph's" do
    plain = Album.create!( title: "Plain" )
    listed = Album.create!( title: "Listed", map_listed: true )

    assert_equal [ listed ], Album.listed_on_map.to_a
    assert_not plain.map_listed?
    assert_not plain.respond_to?( :featured? )
  end

  test "nothing_without? says whether taking a photograph away would leave nothing of the album" do
    album = Album.create!( title: "Few" )
    one = album.photos.create!( position: 1 )
    assert album.nothing_without?( one )

    two = album.photos.create!( position: 2 )
    assert_not album.nothing_without?( one )

    two.destroy
    passage = album.passages.create!( heading: "A chapter", position: 1 )
    assert_not album.nothing_without?( one )

    passage.destroy
    album.update!( description: "A few words" )
    assert_not album.nothing_without?( one )
  end

  test "podium is the five photographs an album is shown by, the ones visitors have looked at longest first, the order of the album breaking a tie" do
    album = Album.create!( title: "Seven" )
    photos = 7.times.map { |i| album.photos.create!( position: i + 1, dwell_seconds: [ 0, 40, 0, 90, 5, 40, 1 ][ i ] ) }

    assert_equal [ photos[ 3 ], photos[ 1 ], photos[ 5 ], photos[ 4 ], photos[ 6 ] ], album.podium
  end

  test "an album nobody has looked at is shown by its first photographs, as the album runs" do
    album = Album.create!( title: "Unseen" )
    photos = 3.times.map { |i| album.photos.create!( position: i + 1 ) }

    assert_equal photos, album.podium
  end

  test "an album is where it is written that it is, or else in the smallest area most of its photographs were taken in" do
    album = Album.create!( title: "a trip" )
    assert_nil album.place

    { [ "ponte Umberto I, Roma, Italia", "Roma, Italia", "Roma, Italia", "Firenze, Italia", nil, "" ] => "Roma, Italia", [ "Roma, Italia", "Firenze, Italia" ] => "Italia", [ "Roma, Italia", "Paris, France" ] => nil,
      [ "pont de l'Archevêché, Paris, France" ] => "pont de l'Archevêché, Paris, France", [ "Paris,France", "Paris , France", "Lyon, France" ] => "Paris, France" }.each do |places, area|
      album.photos.destroy_all
      places.each_with_index { |place, i| album.photos.create!( position: i + 1, place: place ) }
      assert_equal [ area ], [ album.reload.place ], places.inspect
    end

    album.update!( location: "Île-de-France, France" )
    assert_equal [ "Île-de-France, France", "Paris, France" ], [ album.place, album.area ]
  end

  test "a photograph put on the podium by hand stands where it was put, and the other places go to the ones looked at longest" do
    album = Album.create!( title: "By hand" )
    photos = 4.times.map { |i| album.photos.create!( position: i + 1, dwell_seconds: [ 9, 30, 2, 1 ][ i ] ) }
    photos[ 3 ].update!( podium_place: 1 )

    assert_equal [ photos[ 3 ], photos[ 1 ], photos[ 0 ], photos[ 2 ] ], album.reload.podium
    assert_equal 1, album.podium_rank( photos[ 3 ] )
    assert_equal 2, album.podium_rank( photos[ 1 ] )
  end

  test "a place set by hand beyond the photographs there are lands after the last of them" do
    album = Album.create!( title: "Three" )
    photos = 3.times.map { |i| album.photos.create!( position: i + 1, dwell_seconds: [ 3, 2, 1 ][ i ] ) }
    photos[ 0 ].update!( podium_place: 5 )

    assert_equal [ photos[ 1 ], photos[ 2 ], photos[ 0 ] ], album.reload.podium
  end

  test "the picture chosen for the map must be one of the album's own photographs" do
    album = Album.create!( title: "Mine" )
    own = album.photos.create!( position: 1 )
    foreign = Album.create!( title: "Other" ).photos.create!( position: 1 )

    album.map_photo = own
    assert album.valid?

    album.map_photo = foreign
    assert_not album.valid?
    assert_includes album.errors[ :map_photo ], "must be one of this album's own photographs"

    album.map_photo = nil
    assert album.valid?
  end

  test "deleting the photograph chosen for the map leaves the album standing, with none chosen" do
    album = Album.create!( title: "Mine" )
    photo = album.photos.create!( position: 1 )
    album.update!( map_photo: photo )

    photo.destroy

    assert_nil album.reload.map_photo_id
  end

  test "an album can be destroyed with a photograph of its own chosen for the map" do
    album = Album.create!( title: "Mine" )
    album.update!( map_photo: album.photos.create!( position: 1 ) )

    assert_difference( [ "Album.count", "Photo.count" ], -1 ) do
      album.destroy
    end
  end

  private
    def attach_photo!( album, io:, filename: )
      photo = album.photos.create!( position: album.photos.maximum( :position ).to_i + 1 )
      photo.image.attach( io: io, filename: filename, content_type: "image/jpeg" )
      photo.refresh_from_exif!
      photo
    end
end

#	album_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
