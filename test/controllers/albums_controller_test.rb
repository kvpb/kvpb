require "test_helper"

class AlbumsControllerTest < ActionDispatch::IntegrationTest
  test "index lists only published albums for guests" do
    published = Album.create!( title: "Published", published_at: 1.day.ago )
    draft = Album.create!( title: "Draft" )

    get see_path

    assert_response :success
    assert_match published.title, response.body
    assert_no_match draft.title, response.body
  end

  test "a photograph shown alone and a Cover Flow's central cover keep square corners, its side photographs being clipped to a rectangle" do
    solo = Album.create!( title: "Alone", published_at: 2.days.ago )
    attach_photo!( solo, io: File.open( file_fixture( "sample.jpg" ) ), filename: "solo.jpg" )
    flow = Album.create!( title: "Several", published_at: 1.day.ago )
    2.times { |i| attach_photo!( flow, io: File.open( file_fixture( "sample.jpg" ) ), filename: "flow#{ i }.jpg" ) }

    get see_path

    assert_response :success
    assert_select ".album_solo img.album_photo", count: 1
    assert_select ".album_solo img.album_photo[data-controller~='squircle-clip']", count: 0
    assert_select ".album_cover_flow img.cover_flow_cover", count: 1
    assert_select ".album_cover_flow img.cover_flow_cover[data-controller~='squircle-clip']", count: 0
    assert_select ".album_cover_flow img.cover_flow_side", count: 1
    assert_select ".album_cover_flow img.cover_flow_side[data-controller~='squircle-clip'][data-squircle-clip-radius-value='0']", count: 1
    # assert_select ".album_cover_flow img.cover_flow_side[data-controller~='squircle-clip']", count: 0
    # assert_select ".album_cover_flow img.cover_flow_side[data-controller~='squircle-clip']", count: 1
  end

  test "an album's own page sets every one of its photographs with square corners, and so does a Cover Flow, every photograph of it but the central cover being clipped to a rectangle" do
    album = Album.create!( title: "Five", published_at: 1.day.ago )
    5.times { |i| attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "five#{ i }.jpg" ) }

    get see_path
    assert_select ".album_cover_flow img.cover_flow_side", count: 2
    assert_select ".album_cover_flow img.cover_flow_hint", count: 2
    assert_select ".album_cover_flow img.cover_flow_side[data-controller~='squircle-clip'][data-squircle-clip-radius-value='0']", count: 2
    # assert_select ".album_cover_flow img.cover_flow_side[data-controller~='squircle-clip']", count: 0
    # assert_select ".album_cover_flow img.cover_flow_side[data-controller~='squircle-clip']", count: 2
    assert_select ".album_cover_flow img.cover_flow_hint[data-controller~='squircle-clip'][data-squircle-clip-radius-value='0']", count: 2
    # assert_select ".album_cover_flow img.cover_flow_hint[data-controller~='squircle-clip']", count: 2
    assert_select ".album_cover_flow img.cover_flow_cover[data-controller~='squircle-clip']", count: 0
    assert_select ".album_cover_flow img[data-controller~='squircle-clip']:not([data-squircle-clip-radius-value='0'])", count: 0
    # assert_select ".album_cover_flow img[data-controller~='squircle-clip']", count: 0

    get album_path( album )
    assert_response :success
    assert_select "img.album_photo", count: 5
    assert_select "img.album_photo[data-controller~='squircle-clip']", count: 0
  end

  test "a Cover Flow is a podium: the photograph visitors have looked at longest in the middle, the next two at its sides, the next two behind, and those placed by hand where they were placed" do
    album = album_in( 2024, title: "Podium" )
    photos = 5.times.map { |i| attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "p#{ i }.jpg" ) }
    { 3 => 90, 1 => 50, 4 => 30, 0 => 10, 2 => 1 }.each { |i, seconds| photos[ i ].update!( dwell_seconds: seconds ) }

    get see_path

    assert_select "img.cover_flow_cover[src$='/p3.jpg']"
    assert_select "img.cover_flow_side_left[src$='/p1.jpg']"
    assert_select "img.cover_flow_side_right[src$='/p4.jpg']"
    assert_select "img.cover_flow_hint_left[src$='/p0.jpg']"
    assert_select "img.cover_flow_hint_right[src$='/p2.jpg']"

    photos[ 2 ].place_on_podium!( 1 )

    get see_path

    assert_select "img.cover_flow_cover[src$='/p2.jpg']"
    assert_select "img.cover_flow_side_left[src$='/p3.jpg']"
    assert_select "img.cover_flow_hint_right[src$='/p0.jpg']"
  end

  test "on an album's own page the admin is told which photographs stand on the podium, and which of them by hand" do
    album = album_in( 2024, title: "Two shots" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "a.jpg" )
    second = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "b.jpg" )
    second.update!( podium_place: 1 )

    get album_path( album )

    assert_select "p.photo_edit_link", text: /on the podium/, count: 0

    sign_in_as( users( :one ) )
    get album_path( album )

    assert_select "p.photo_edit_link", text: "1st on the podium, set by hand"
    assert_select "p.photo_edit_link", text: "2nd on the podium"
  end

  test "a photograph shown by itself carries its own title, whatever album it is in, and an album's title only where the picture is all there is of the album, its own title first" do
    several = album_in( 2024, title: "The album's title" )
    titled = attach_photo!( several, io: File.open( file_fixture( "sample.jpg" ) ), filename: "titled.jpg", featured: true )
    titled.update!( title: "Its own title" )
    attach_photo!( several, io: File.open( file_fixture( "sample.jpg" ) ), filename: "other.jpg" )
    alone = featured_in( 2023, title: "Alone title" )

    get see_path

    assert_select "#photo-#{ titled.id } .album_title", text: "Its own title"
    assert_select "#album-#{ alone.identifier } .album_title", text: "Alone title"
    assert_no_match "The album's title", response.body

    alone.photos.first.update!( title: "Its own wins" )

    get see_path

    assert_select "#album-#{ alone.identifier } .album_title", text: "Its own wins"
  end

  test "an album's own page sets the title of a photograph under it" do
    album = album_in( 2024, title: "Two shots" )
    first = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "a.jpg" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "b.jpg" )
    first.update!( title: "The first one" )

    get album_path( album )

    assert_select ".album_photo_entry .album_meta .album_title", count: 1, text: "The first one"
  end

  test "a Cover Flow is laid out by its stylesheet from the proportions of its pictures, and by no script" do
    flow = Album.create!( title: "Several", published_at: 1.day.ago )
    3.times { |i| attach_photo!( flow, io: File.open( file_fixture( "sample.jpg" ) ), filename: "flow#{ i }.jpg" ) }

    get see_path

    assert_select ".cover_flow_stage[style]", count: 1 do |stage|
      proportions = stage.first[ "style" ].scan( /--(\w+): ([\d.]+)/ ).to_h.transform_values( &:to_f )
      assert_equal %w[ middle left right far_left far_right ], proportions.keys
      assert proportions.values.first( 3 ).all?( &:positive? )
      assert_equal [ 0.0, 0.0 ], proportions.values.last( 2 )
    end
    assert_select "[data-controller~='cover-flow-depth']", count: 0
  end

  test "a Cover Flow's side photos are kept between the top and bottom of its central cover, not cut off by the stage" do
    flow = Album.create!( title: "Several", published_at: 1.day.ago )
    5.times { |i| attach_photo!( flow, io: File.open( file_fixture( "sample.jpg" ) ), filename: "flow#{ i }.jpg" ) }

    get see_path

    assert_select ".cover_flow_stage img.cover_flow_side[data-medallion-physics-bounds-selector-value='.cover_flow_cover']", count: 2
    assert_select ".cover_flow_stage img.cover_flow_hint[data-medallion-physics-bounds-selector-value='.cover_flow_cover']", count: 2
    assert_select ".cover_flow_stage img.cover_flow_cover[data-medallion-physics-bounds-selector-value]", count: 0
  end

  test "index lists drafts too for a signed-in admin" do
    draft = Album.create!( title: "Draft" )
    sign_in_as( users( :one ) )

    get see_path

    assert_match draft.title, response.body
  end

  test "index redirects guests to root when the gallery is empty" do
    get see_path

    assert_redirected_to root_path
  end

  test "index still renders for a signed-in admin when the gallery is empty" do
    sign_in_as( users( :one ) )

    get see_path

    assert_response :success
  end

  test "show renders a published album for guests" do
    album = Album.create!( title: "Published", published_at: 1.day.ago )
    get album_path( album )
    assert_response :success
  end

  test "show 404s a draft for guests" do
    album = Album.create!( title: "Draft" )
    get album_path( album )
    assert_response :not_found
  end

  test "new requires a signed-in admin" do
    get new_album_path
    assert_redirected_to root_path

    sign_in_as( users( :two ) )
    get new_album_path
    assert_redirected_to root_path
  end

  test "create requires a signed-in admin" do
    assert_no_difference( "Album.count" ) do
      post backend_gallery_path, params: { album: { title: "Someone's trip" } }
    end
  end

  test "create builds a draft album by default" do
    sign_in_as( users( :one ) )

    assert_difference( "Album.count", 1 ) do
      post backend_gallery_path, params: { album: { title: "New Trip" } }
    end

    assert_not Album.find_by!( identifier: "new-trip" ).published?
  end

  test "update lets an admin publish" do
    sign_in_as( users( :one ) )
    album = Album.create!( title: "Draft" )

    patch backend_album_path( album ), params: { album: { published_at: Time.current } }

    assert album.reload.published?
  end

  test "update without new photos leaves existing photos untouched" do
    sign_in_as( users( :one ) )
    album = Album.create!( title: "With Photos" )
    attach_photo!( album, io: StringIO.new( "fake" ), filename: "a.jpg" )

    patch backend_album_path( album ), params: { album: { title: "Renamed" } }

    assert_equal 1, album.reload.photos.count
    assert_equal "Renamed", album.title
  end

  test "update with new photos adds to the existing set" do
    sign_in_as( users( :one ) )
    album = Album.create!( title: "With Photos" )
    attach_photo!( album, io: StringIO.new( "fake" ), filename: "a.jpg" )

    patch backend_album_path( album ), params: { album: { photos: [ fixture_file_upload( "test/fixtures/files/sample.jpg", "image/jpeg" ) ] } }

    assert_equal 2, album.reload.photos.count
  end

  test "create derives the captured period from the uploaded photos' own EXIF" do
    sign_in_as( users( :one ) )

    post backend_gallery_path, params: { album: { title: "EXIF Trip", photos: [
      fixture_file_upload( "test/fixtures/files/sample_early.jpg", "image/jpeg" ),
      fixture_file_upload( "test/fixtures/files/sample_late.jpg", "image/jpeg" )
    ] } }

    album = Album.find_by!( identifier: "exif-trip" )
    assert_equal Date.new( 2024, 3, 15 ), album.taken_from
    assert_equal Date.new( 2024, 8, 22 ), album.taken_until
  end

  test "update recomputes the captured period once new photos are attached" do
    sign_in_as( users( :one ) )
    album = Album.create!( title: "Growing Trip" )
    attach_photo!( album, io: File.open( file_fixture( "sample_early.jpg" ) ), filename: "early.jpg" )
    album.refresh_captured_period!

    patch backend_album_path( album ), params: { album: { photos: [ fixture_file_upload( "test/fixtures/files/sample_late.jpg", "image/jpeg" ) ] } }

    assert_equal Date.new( 2024, 3, 15 ), album.reload.taken_from
    assert_equal Date.new( 2024, 8, 22 ), album.taken_until
  end

  test "destroy requires a signed-in admin" do
    album = Album.create!( title: "Published", published_at: 1.day.ago )
    assert_no_difference( "Album.count" ) do
      delete backend_album_path( album )
    end
  end

  test "a HEIC in an album is shown through the JPEG made of it, never as the HEIC itself" do
    album = Album.create!( title: "Phone", published_at: 1.day.ago )
    photo = album.photos.create!( position: 1 )
    photo.image.attach( io: File.open( file_fixture( "sample_full_exif.heic" ) ), filename: "IMG_0001.HEIC", content_type: "image/heic" )
    photo.refresh_from_exif!
    skip "ImageMagick can't read a HEIC on this machine" if photo.camera.blank?

    get see_path

    assert_response :success
    assert_select "img.album_photo[src*='/representations/']", count: 1
    assert_select "img.album_photo[src*='/blobs/']", count: 0
    assert_equal "IMG_0001.HEIC", photo.image.filename.to_s
  end

  test "the gallery opens on the newest year, and the footer leads to the year before it" do
    album_in( 2025, title: "Alpha 2025" )
    album_in( 2023, title: "Beta 2023" )

    get see_path

    assert_response :success
    assert_select "h2.gallery_heading", text: "2025"
    assert_match "Alpha 2025", response.body
    assert_no_match "Beta 2023", response.body
    assert_select "#footer_menu a[href='#{ see_path( year: 2023 ) }']", text: "previous year"
    assert_select "#footer_menu a", text: "next year", count: 0
  end

  test "a year is shown by asking for it, with the footer leading on toward the present" do
    album_in( 2025, title: "Alpha 2025" )
    album_in( 2024, title: "Beta 2024" )
    album_in( 2023, title: "Gamma 2023" )

    get see_path( year: 2024 )

    assert_select "h2.gallery_heading", text: "2024"
    assert_match "Beta 2024", response.body
    assert_no_match "Alpha 2025", response.body
    assert_no_match "Gamma 2023", response.body
    assert_select "#footer_menu a[href='#{ see_path( year: 2023 ) }']", text: "previous year"
    assert_select "#footer_menu a[href='#{ see_path( year: 2025 ) }']", text: "next year"
  end

  test "a year nothing was photographed in is no page at all, nor is anything that isn't a year" do
    album_in( 2025 )

    [ 1999, "featured", "nonsense" ].each do |year|
      get see_path( year: year )
      assert_response :not_found, "year #{ year.inspect }"
    end
    get "#{ see_path }?year[]=2025"
    assert_response :not_found
  end

  test "albums with no date at all are the last page, after the oldest year" do
    album_in( 2022, title: "Dated one" )
    album_in( nil, title: "Timeless one" )

    get see_path( year: 2022 )
    assert_select "#footer_menu a[href='#{ see_path( year: "OUTATIME" ) }']", text: "previous year"

    get see_path( year: "OUTATIME" )
    assert_response :success
    assert_select "h2.gallery_heading.sometime", text: "sometime"
    assert_match "Timeless one", response.body
    assert_no_match "Dated one", response.body
    assert_select "#footer_menu a[href='#{ see_path( year: 2022 ) }']", text: "next year"
  end

  test "the former address of the page of the albums with no date leads to the one it has" do
    album_in( nil, title: "Timeless one" )

    # what it was called before, and lower case, lead to it
    %w[ undated sometime outatime ].each do |former|
      get "/gallery?year=#{ former }"
      assert_response :moved_permanently
      assert_redirected_to see_path( year: "OUTATIME" )
    end
    assert_response :moved_permanently
    follow_redirect!
    assert_match "Timeless one", response.body
  end

  test "there is no page zero while nothing is featured, and the gallery opens on its newest year" do
    album_in( 2025, title: "Ordinary" )

    get see_path

    assert_select "h2.gallery_heading", count: 1, text: "2025"
  end

  test "the featured works are page zero: the gallery opens on them with no title, ahead of every year, with only them on it, and its one button says last year" do
    album_in( 2025, title: "Ordinary" )
    featured_in( 2019, title: "Beloved" )

    get see_path

    assert_select "h2.gallery_heading", count: 0
    assert_no_match "featured works", response.body
    assert_match "Beloved", response.body
    assert_no_match "Ordinary", response.body
    assert_select "#footer_menu a", count: 1
    assert_select "#footer_menu a[href='#{ see_path( year: 2025 ) }']", text: "last year"

    get see_path( year: 2025 )
    assert_select "#footer_menu a[href='#{ see_path }']", text: "next year"
    assert_select "#footer_menu a[href='#{ see_path( year: 2019 ) }']", text: "previous year"
  end

  test "a featured work is shown on page zero as well as on the page of its year, which is a page though everything in it is featured" do
    album_in( 2024, title: "Kept in place" )
    featured_in( 2024, title: "Loved and kept" )
    featured_in( 2019, title: "Alone in its year" )

    get see_path
    assert_select "h2.gallery_heading", count: 0
    assert_match "Loved and kept", response.body
    assert_match "Alone in its year", response.body
    assert_no_match "Kept in place", response.body

    get see_path( year: 2024 )
    assert_match "Kept in place", response.body
    assert_match "Loved and kept", response.body
    assert_select "#footer_menu a[href='#{ see_path( year: 2019 ) }']", text: "previous year"

    get see_path( year: 2019 )
    assert_response :success
    assert_select "h2.gallery_heading", text: "2019"
    assert_match "Alone in its year", response.body
  end

  test "page zero's one button says this year when the newest year is the current one, entire, and last year when it is not" do
    album_in( Date.current.year - 1, title: "Before" )
    featured_in( 2019, title: "Beloved" )

    get see_path
    assert_select "#footer_menu a", count: 1
    assert_select "#footer_menu a[href='#{ see_path( year: Date.current.year - 1 ) }']", text: "last year"

    album_in( Date.current.year, title: "Now" )

    get see_path
    assert_select "#footer_menu a", count: 1
    assert_select "#footer_menu a[href='#{ see_path( year: Date.current.year ) }']", text: "this year"
  end

  test "a featured work that is still a draft makes no page zero for a guest, and does for the admin" do
    album_in( 2025, title: "Ordinary" )
    featured_in( 2019, title: "Secret", published: false )

    get see_path
    assert_select "h2.gallery_heading", text: "2025"
    assert_no_match "Secret", response.body

    sign_in_as( users( :one ) )
    get see_path
    assert_select "h2.gallery_heading", count: 0
    assert_match "Secret", response.body
    assert_no_match "Ordinary", response.body
  end

  test "a featured photograph of an album of several is shown on page zero by itself, with none of its album's title or Cover Flow, while its album stays what it was on the page of its year" do
    album = album_in( 2024, title: "Brittany" )
    first = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "first.jpg", featured: true )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "second.jpg" )
    third = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "third.jpg", featured: true )

    get see_path

    assert_select "div.album_solo", count: 2
    assert_select "#photo-#{ first.id }.album_solo img.album_photo"
    assert_select "#photo-#{ third.id }.album_solo img.album_photo"
    assert_select "a.album_cover_flow", count: 0
    assert_no_match "Brittany", response.body

    get see_path( year: 2024 )

    assert_select "a.album_cover_flow#album-#{ album.identifier }", count: 1
    assert_select "div.album_solo", count: 0
  end

  test "page zero lists the featured works newest first, each by its own date, or by its album's where it has none" do
    several = album_in( 2024, title: "Several" )
    recent = attach_photo!( several, io: File.open( file_fixture( "sample.jpg" ) ), filename: "recent.jpg", featured: true )
    recent.update!( taken_at: Time.utc( 2024, 5, 1, 12 ), taken_at_overridden: true )
    old = attach_photo!( several, io: File.open( file_fixture( "sample.jpg" ) ), filename: "old.jpg", featured: true )
    old.update!( taken_at: Time.utc( 2019, 2, 1, 12 ), taken_at_overridden: true )
    single = featured_in( 2021, title: "Single" )

    get see_path

    assert_equal [ "photo-#{ recent.id }", "album-#{ single.identifier }", "photo-#{ old.id }" ], css_select( "div.album_solo" ).map { |node| node[ "id" ] }
  end

  test "a featured work carries its album's title only where it is all there is of the album" do
    alone = featured_in( 2024, title: "All alone" )
    several = album_in( 2023, title: "Not alone" )
    attach_photo!( several, io: File.open( file_fixture( "sample.jpg" ) ), filename: "one.jpg", featured: true )
    attach_photo!( several, io: File.open( file_fixture( "sample.jpg" ) ), filename: "two.jpg" )

    get see_path

    assert_select "#album-#{ alone.identifier } .album_title", text: "All alone"
    assert_select ".album_title", count: 1
    assert_no_match "Not alone", response.body
  end

  test "under a featured photograph of an album of several the admin is offered to edit the photograph as well as the album" do
    album = album_in( 2024, title: "Two shots" )
    featured = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "kept.jpg", featured: true )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "other.jpg" )
    sign_in_as( users( :one ) )

    get see_path

    assert_select "#photo-#{ featured.id } a.photo_edit_link[href='#{ edit_photo_path( album, featured ) }']", text: "Edit photo"
    assert_select "#photo-#{ featured.id } a.photo_edit_link[href='#{ edit_album_path( album ) }']", text: "Edit album"
  end

  test "the map of the years at the foot of a page has a square for each year, the one being shown outlined" do
    album_in( 2025 )
    album_in( 2023 )

    get see_path( year: 2023 )

    assert_select "#year_map .year_map_tile", count: 2
    assert_select "#year_map .year_map_year[style='--label_ems: 2.224']", count: 2
    assert_select "#year_map .year_map_year.year_map_figures", count: 2
    assert_select "#year_map .year_map_tile[href='#{ see_path( year: 2025 ) }']", text: /2025/
    assert_select "#year_map .year_map_tile[aria-current='true']", count: 1
    assert_select "#year_map .year_map_tile[aria-current='true'][href='#{ see_path( year: 2023 ) }']"
  end

  test "the featured works have no square on the map until Karl switches it on, and nothing is outlined on page zero" do
    album_in( 2025, title: "Ordinary" )
    featured_in( 2019, title: "Beloved" )

    get see_path

    assert_select "#year_map .year_map_tile", count: 2
    assert_select "#year_map .year_map_tile[aria-label]", count: 0
    assert_select "#year_map .year_map_tile[href='#{ see_path }']", count: 0
    assert_select "#year_map .year_map_tile[aria-current='true']", count: 0
  end

  test "switched on, the featured works are the first square of the map, outlined when page zero is shown, leading to the gallery's own address, with no lettering of their own" do
    Setting.current.update!( featured_works_visible: true )
    album_in( 2025, title: "Ordinary" )
    featured_in( 2019, title: "Beloved" )

    get see_path

    assert_select "#year_map .year_map_tile", count: 3
    assert_select "#year_map > .year_map_tile:first-child[href='#{ see_path }'][aria-label='the featured works']"
    assert_select "#year_map > .year_map_tile:first-child .year_map_label", count: 0
    assert_equal "", css_select( "#year_map > .year_map_tile:first-child" ).first.text.strip
    assert_select "#year_map .year_map_tile[href='#{ see_path( year: 2019 ) }'] .year_map_year", text: "2019"
    assert_select "#year_map .year_map_tile[aria-current='true']", count: 1
    assert_select "#year_map .year_map_tile[aria-current='true'][href='#{ see_path }']"

    get see_path( year: 2025 )

    assert_select "#year_map > .year_map_tile:first-child[href='#{ see_path }']"
    assert_select "#year_map .year_map_tile[aria-current='true'][href='#{ see_path( year: 2025 ) }']", count: 1
  end

  test "each year on the map is shown by the photograph visitors have looked at longest, held back until it is scrolled to" do
    album = album_in( 2024 )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "quiet.jpg" )
    famous = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "famous.jpg" )
    famous.update!( dwell_seconds: 120 )

    get see_path

    assert_select "#year_map img.year_map_image", count: 1
    assert_select "#year_map img.year_map_image[src*='/representations/'][src$='/famous.jpg'][loading='lazy']"
  end

  # test "the squares of the map are power-5 squircles, like the site's other rounded photographs, their corners a seventh of a side, and the lettering on each is cut by the same shape" do
  #   album = album_in( 2024 )
  #   attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "round.jpg" )
  #
  #   get see_path
  #
  #   assert_select "#year_map .year_map_clip[data-controller~='squircle-clip']", count: 1
  #   assert_select "#year_map .year_map_clip[data-squircle-clip-radius-ratio-value='#{ 1.0 / 7 }']", count: 1
  #   assert_select "#year_map .year_map_clip img.year_map_image", count: 1
  #   assert_select "#year_map .year_map_clip .year_map_label", count: 1
  #   assert_select "#year_map img.year_map_image[data-controller~='squircle-clip']", count: 0
  # end

  test "the squares of the map have straight corners, no squircle on them, and the lettering on each is cut by the square's own box" do
    album = album_in( 2024 )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "round.jpg" )

    get see_path

    assert_select "#year_map .year_map_clip", count: 1
    assert_select "#year_map .year_map_clip[data-controller]", count: 0
    assert_select "#year_map [data-controller~='squircle-clip']", count: 0
    assert_select "#year_map .year_map_clip img.year_map_image", count: 1
    assert_select "#year_map .year_map_clip .year_map_label", count: 1
  end

  test "what Karl lists by hand is a square of its own on the map, titled, dated, and shown by the picture he picked" do
    album = album_in( 2024, title: "Brittany", from: Date.new( 2024, 7, 1 ), date: Date.new( 2024, 7, 9 ), listed: true, map_title: "Summer in Brittany" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "one.jpg" )
    second = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "two.jpg" )
    album.update!( map_photo: second )

    get see_path

    assert_select "#year_map .year_map_tile", count: 2
    assert_select "#year_map .year_map_title", text: "Summer in Brittany"
    assert_select "#year_map .year_map_title[style^='--label_ems: ']"
    assert_select "#year_map .year_map_date", text: "from July 1, 2024 to July 9, 2024"
    assert_select "#year_map .year_map_tile[href='#{ album_path( album ) }'] img[src$='/two.jpg']"
  end

  test "a single photograph listed by hand leads to itself on its year's page" do
    album = album_in( 2024, title: "One shot", listed: true )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "alone.jpg" )

    get see_path

    assert_select "#year_map .year_map_tile[href='#{ see_path( year: 2024, anchor: "album-#{ album.identifier }" ) }']"
    assert_select "#album-#{ album.identifier }.album_solo"
  end

  test "a single photograph listed by hand that is a featured work leads to itself on its year's page, where it is shown, as it is on page zero" do
    album = album_in( 2024, title: "One shot", listed: true )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "loved.jpg", featured: true )

    get see_path

    assert_select "#year_map .year_map_tile[href='#{ see_path( year: 2024, anchor: "album-#{ album.identifier }" ) }']"
    assert_select "#album-#{ album.identifier }.album_solo"

    get see_path( year: 2024 )
    assert_select "#album-#{ album.identifier }.album_solo"
  end

  test "a photograph's lens and camera are one line, the lens first, a comma and a space between them, and either one alone has no comma" do
    both = attach_photo!( album_in( 2024, title: "Both" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "both.jpg" )
    both.update!( lens: "AF Nikkor 50mm f/1.8D", lens_overridden: true, camera: "F6, Velvia 100", camera_overridden: true )
    lens_only = attach_photo!( album_in( 2024, title: "Lens only" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "lens.jpg" )
    lens_only.update!( lens: "AI-s Nikkor 20mm f/2.8", lens_overridden: true, camera: nil, camera_overridden: true )
    camera_only = attach_photo!( album_in( 2024, title: "Camera only" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "camera.jpg" )
    camera_only.update!( lens: nil, lens_overridden: true, camera: "D3", camera_overridden: true )
    neither = attach_photo!( album_in( 2024, title: "Neither" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "neither.jpg" )
    neither.update!( lens: nil, lens_overridden: true, camera: nil, camera_overridden: true )

    get see_path( year: 2024 )

    assert_select "#album-both .album_gear", text: "AF Nikkor 50mm f/1.8D, F6, Velvia 100"
    assert_select "#album-both .album_gear .album_lens", text: "AF Nikkor 50mm f/1.8D"
    assert_select "#album-both .album_gear .album_camera", text: "F6, Velvia 100"
    assert_select "#album-lens-only .album_gear", text: "AI-s Nikkor 20mm f/2.8"
    assert_select "#album-camera-only .album_gear", text: "D3"
    assert_select "#album-neither .album_gear", count: 0
  end

  test "a place is set with the typographic apostrophe, as a title is: a French name is written as a printed one" do
    photo = attach_photo!( album_in( 2024, title: "On the bridge" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "bridge.jpg" )
    photo.update!( place: "pont de l'Archevêché, Paris, France", place_overridden: true )

    get see_path( year: 2024 )

    assert_select "#album-on-the-bridge .album_location", text: "pont de l\u2019Archevêché, Paris, France"
  end

  test "an album of several photographs says where most of them were taken, or where it is written that it is, and its form says so" do
    album = album_in( 2024, title: "A trip" )
    [ "ponte Umberto I, Roma, Italia", "Roma, Italia", "Firenze, Italia" ].each_with_index do |place, i|
      attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "trip#{ i }.jpg" ).update!( place: place, place_overridden: true )
    end

    get see_path( year: 2024 )
    assert_equal [ "Roma, Italia" ], css_select( "#album-a-trip .album_location" ).map( &:text )

    album.update!( location: "l'Italia" )
    get see_path( year: 2024 )
    assert_equal [ "l\u2019Italia" ], css_select( "#album-a-trip .album_location" ).map( &:text )

    sign_in_as( users( :one ) )
    get edit_album_path( album )
    assert_select "input[name='album[location]'][value=\"l'Italia\"][placeholder='Roma, Italia']", count: 1
  end

  test "an admin sees an Edit album link on every album of the gallery, and a guest sees none" do
    album = album_in( 2025, title: "Mine" )

    get see_path
    assert_select "a.photo_edit_link", count: 0

    sign_in_as( users( :one ) )
    get see_path
    assert_select "a.photo_edit_link[href='#{ edit_album_path( album ) }']", text: "Edit album"
  end

  test "the form for an album offers its place on the map, and no longer its being a featured work, which is a photograph's" do
    sign_in_as( users( :one ) )
    album = album_in( 2024, title: "Two shots" )
    2.times { |i| attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "shot#{ i }.jpg" ) }

    get edit_album_path( album )

    assert_select "input[type=checkbox][name='album[featured]']", count: 0
    assert_select "input[type=checkbox][name='album[map_listed]']"
    assert_select "input[name='album[map_title]']"
    assert_select "select[name='album[map_photo_id]'] option", count: 3
  end

  test "update lets an admin list an album on the map, title it there, and pick its picture" do
    sign_in_as( users( :one ) )
    album = album_in( 2024, title: "Two shots" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "first.jpg" )
    second = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "second.jpg" )

    patch backend_album_path( album ), params: { album: { map_listed: "1", map_title: "Roadtrip", map_photo_id: second.id } }

    album.reload
    assert album.map_listed?
    assert_equal "Roadtrip", album.map_title
    assert_equal second, album.map_photo
  end

  test "update refuses a picture for the map that isn't one of the album's own" do
    sign_in_as( users( :one ) )
    album = album_in( 2024, title: "Mine" )
    other = attach_photo!( album_in( 2023, title: "Other" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "other.jpg" )

    patch backend_album_path( album ), params: { album: { map_photo_id: other.id } }

    assert_response :unprocessable_entity
    assert_nil album.reload.map_photo_id
  end

  test "a guest can't list anything on the map" do
    album = album_in( 2024, title: "Mine" )

    patch backend_album_path( album ), params: { album: { map_listed: "1" } }

    assert_not album.reload.map_listed?
  end

  test "a JPEG in an album is shown through the JPEG made of it, never as the original itself" do
    album = album_in( 2025, title: "Plain JPEG" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "sample.jpg" )

    get see_path
    assert_select "img.album_photo[src*='/representations/']", count: 1
    assert_select "img.album_photo[src*='/blobs/']", count: 0

    get album_path( album )
    assert_select "img.album_photo[src*='/representations/']", count: 1
    assert_select "img.album_photo[src*='/blobs/']", count: 0
  end

  test "a picture is held back until it is scrolled to, with the room it will take kept for it" do
    album = album_in( 2025, title: "Tall" )
    photo = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "tall.jpg" )
    photo.image.blob.update!( metadata: { "width" => 6000, "height" => 4000 } )

    get see_path

    assert_select "img.album_photo[loading='lazy'][width='3200'][height='2133']", count: 1
  end

  test "the map of the years is the first thing on a page of the gallery, and the navigation carries none, on that page or any other" do
    album = album_in( 2024, title: "Mine" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "mine.jpg" )
    album_in( 2025 )

    get see_path( year: 2024 )

    assert_select "#gallery > #year_map:first-child .year_map_tile", count: 2
    assert_select "#nav_year_map", count: 0

    get album_path( album )
    assert_select "#nav_year_map", count: 0

    get root_path
    assert_response :success
    assert_select "#nav_year_map", count: 0
  end

  test "the map of the years in the navigation, which no page draws for the present, is kept and still draws: after a divider, scrolling to the year being shown" do
    album_in( 2025 )
    album_in( 2023, title: "Past" )

    html = Nokogiri::HTML.fragment( ApplicationController.render( partial: "application/gallery_nav_map", assigns: { page: 2023 } ) )

    assert_select html, "hr + #nav_year_map[data-controller~='year-map-scroll']"
    assert_select html, "#nav_year_map .year_map_tile", count: 2
    assert_select html, "#nav_year_map .year_map_tile[aria-current='true'][href='#{ see_path( year: 2023 ) }']"
  end

  test "kept, it shows an album's own page's year, and the albums with no date as the page they are" do
    album = album_in( 2024, title: "Mine" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "mine.jpg" )
    album_in( nil, title: "Whenever" )

    of_the_album = Nokogiri::HTML.fragment( ApplicationController.render( partial: "application/gallery_nav_map", assigns: { album: album } ) )
    timeless = Nokogiri::HTML.fragment( ApplicationController.render( partial: "application/gallery_nav_map", assigns: { page: YearMap::SOMETIME } ) )

    assert_select of_the_album, "#nav_year_map .year_map_tile[aria-current='true'][href='#{ see_path( year: 2024 ) }']"
    assert_select timeless, "#nav_year_map .year_map_tile[aria-current='true'][href='#{ see_path( year: "OUTATIME" ) }']"
  end

  test "kept, it outlines the year's square on a featured work's own page, and the featured works' on page zero once that square is shown" do
    Setting.current.update!( featured_works_visible: true )
    album_in( 2025 )
    featured = album_in( 2022, title: "Beloved" )
    attach_photo!( featured, io: File.open( file_fixture( "sample.jpg" ) ), filename: "beloved.jpg", featured: true )

    of_the_album = Nokogiri::HTML.fragment( ApplicationController.render( partial: "application/gallery_nav_map", assigns: { album: featured } ) )
    page_zero = Nokogiri::HTML.fragment( ApplicationController.render( partial: "application/gallery_nav_map", assigns: { page: YearMap::FEATURED } ) )

    assert_select of_the_album, "#nav_year_map .year_map_tile[aria-current='true'][href='#{ see_path( year: 2022 ) }']"
    assert_select page_zero, "#nav_year_map > .year_map_tile:first-child[aria-current='true'][href='#{ see_path }']"
  end

  test "the footer of a page of the gallery is a menu: the next year and the previous year, next to each other, the more recent first as the gallery is sorted, and an album's own page has none" do
    album = album_in( 2024, title: "Mine" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "mine.jpg" )
    album_in( 2025 )
    album_in( 2023 )

    get see_path( year: 2024 )

    assert_select "main > #footer_menu > .footer_button[ data-controller='squircle-fill' ]", count: 2
    assert_select "main > #footer_menu > .footer_button:first-child > a[href='#{ see_path( year: 2025 ) }']", text: "next year"
    assert_select "main > #footer_menu > .footer_button:last-child > a[href='#{ see_path( year: 2023 ) }']", text: "previous year"
    assert_select ".pagination", count: 0

    get album_path( album )
    assert_select "#footer_menu", count: 0
  end

  test "an admin is offered, under each photograph of a year, to make it the year's picture on the map, and a guest is not" do
    album = album_in( 2024, title: "Mine" )
    photo = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "mine.jpg" )

    get see_path
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }']", count: 0

    sign_in_as( users( :one ) )
    get see_path
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] button", text: "Use as the picture of 2024 on the map"
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] input[name='photo_id'][value='#{ photo.id }']"
  end

  test "the picture chosen by hand for a year is said to be, to the admin, with the way to take the choice back" do
    chosen = attach_photo!( album_in( 2024, title: "Chosen" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "chosen.jpg" )
    attach_photo!( album_in( 2024, title: "Other" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "other.jpg" )
    YearCover.create!( year: 2024, photo: chosen )
    sign_in_as( users( :one ) )

    get see_path

    assert_select "p.field_hint", text: /you chose/
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] input[name='_method'][value='delete']"
    assert_select "p.photo_edit_link", text: "The picture of 2024 on the map", count: 1
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] button", text: "Use as the picture of 2024 on the map", count: 1
  end

  test "while no picture is chosen for a year the admin is told which the map shows, and how to choose" do
    attach_photo!( album_in( 2024 ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "any.jpg" )
    sign_in_as( users( :one ) )

    get see_path

    assert_select "p.field_hint", text: /visitors have looked at longest/
    assert_select "input[name='_method'][value='delete']", count: 0
  end

  test "the map shows a year by the picture chosen for it" do
    attach_photo!( album_in( 2024, title: "First" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "first.jpg" )
    second = attach_photo!( album_in( 2024, title: "Second" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "second.jpg" )
    YearCover.create!( year: 2024, photo: second )

    get see_path

    assert_select "#year_map .year_map_tile[href='#{ see_path( year: 2024 ) }'] img[src$='/second.jpg']"
  end

  test "an admin is offered, under each featured work, to make it the featured works' picture on the map, once that square is shown, and is told which the map shows" do
    Setting.current.update!( featured_works_visible: true )
    album = album_in( 2024, title: "Beloved" )
    photo = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "beloved.jpg", featured: true )

    get see_path
    assert_select "form[action='#{ year_cover_path( year: :featured ) }']", count: 0

    sign_in_as( users( :one ) )
    get see_path

    assert_select "p.field_hint", text: /picture of the featured works visitors have looked at longest/
    assert_select "form[action='#{ year_cover_path( year: :featured ) }'] button", text: "Use as the picture of the featured works on the map"
    assert_select "form[action='#{ year_cover_path( year: :featured ) }'] input[name='photo_id'][value='#{ photo.id }']"
  end

  test "while the featured works have no square on the map the admin is offered no picture for it" do
    album = album_in( 2024, title: "Beloved" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "beloved.jpg", featured: true )
    sign_in_as( users( :one ) )

    get see_path

    assert_select "form[action='#{ year_cover_path( year: :featured ) }']", count: 0
    assert_select "p.field_hint", count: 0
  end

  test "a featured work on the page of its year is offered to the admin as that year's picture, like any other photograph there" do
    album = album_in( 2024, title: "Beloved" )
    photo = attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "beloved.jpg", featured: true )
    sign_in_as( users( :one ) )

    get see_path( year: 2024 )

    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] button", text: "Use as the picture of 2024 on the map"
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] input[name='photo_id'][value='#{ photo.id }']"
  end

  test "the map shows the featured works by the picture chosen for them" do
    Setting.current.update!( featured_works_visible: true )
    attach_photo!( album_in( 2024, title: "First" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "first.jpg", featured: true )
    second = attach_photo!( album_in( 2023, title: "Second" ), io: File.open( file_fixture( "sample.jpg" ) ), filename: "second.jpg", featured: true )
    YearCover.create!( year: YearCover::FEATURED, photo: second )

    get see_path

    assert_select "#year_map .year_map_tile[href='#{ see_path }'] img[src$='/second.jpg']"
  end

  test "on a featured work's own page the admin is offered the featured works' picture, once their square is shown, as well as its year's" do
    album = album_in( 2024, title: "Two shots" )
    2.times { |i| attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "shot#{ i }.jpg", featured: true ) }
    sign_in_as( users( :one ) )

    get album_path( album )

    assert_select "form[action='#{ year_cover_path( year: :featured ) }']", count: 0
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] button", text: "Use as the picture of 2024 on the map", count: 2

    Setting.current.update!( featured_works_visible: true )
    get album_path( album )

    assert_select "form[action='#{ year_cover_path( year: :featured ) }'] button", text: "Use as the picture of the featured works on the map", count: 2
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] button", text: "Use as the picture of 2024 on the map", count: 2
  end

  test "on an album's own page the admin is offered the featured works' picture under the photographs that are featured works only" do
    Setting.current.update!( featured_works_visible: true )
    album = album_in( 2024, title: "Two shots" )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "kept.jpg", featured: true )
    attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "other.jpg" )
    sign_in_as( users( :one ) )

    get album_path( album )

    assert_select "form[action='#{ year_cover_path( year: :featured ) }'] button", text: "Use as the picture of the featured works on the map", count: 1
    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] button", text: "Use as the picture of 2024 on the map", count: 2
  end

  test "an admin is offered the same under each photograph on an album's own page" do
    album = album_in( 2024, title: "Two shots" )
    2.times { |i| attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "shot#{ i }.jpg" ) }
    sign_in_as( users( :one ) )

    get album_path( album )

    assert_select "form[action='#{ year_cover_path( year: 2024 ) }'] button", text: "Use as the picture of 2024 on the map", count: 2
  end

  private
    def attach_photo!( album, io:, filename:, featured: false )
      photo = album.photos.create!( position: album.photos.maximum( :position ).to_i + 1, featured: featured )
      photo.image.attach( io: io, filename: filename, content_type: "image/jpeg" )
      photo.refresh_from_exif!
      photo
    end

    # An album of one photograph that is a featured work, the kind the gallery's first page shows by itself
    def featured_in( year, **options )
      album = album_in( year, **options )
      attach_photo!( album, io: File.open( file_fixture( "sample.jpg" ) ), filename: "#{ album.title.parameterize }.jpg", featured: true )
      album
    end

    def album_in( year, title: "Album #{ Album.count }", date: nil, from: nil, published: true, listed: false, map_title: nil )
      date ||= year && Date.new( year, 6, 15 )
      Album.create!( title: title, published_at: ( 1.day.ago if published ), taken_from: from || date, taken_until: date, map_listed: listed, map_title: map_title )
    end
end

#	albums_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
