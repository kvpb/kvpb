require "test_helper"

class PlacesControllerTest < ActionDispatch::IntegrationTest
  ZION = [ "Zion", 37.2982, -113.0263 ].freeze
  MOAB = [ "Moab", 38.5733, -109.5498 ].freeze

  # a photograph with its picture
  def photographed( photo )
    photo.image.attach( io: File.open( file_fixture( "sample.jpg" ) ), filename: "sample.jpg", content_type: "image/jpeg" )
    photo
  end

  # what the ground is made of, as the page tells its script
  def ground
    JSON.parse( css_select( "#map_view" ).first[ "data-map-ground-value" ] )
  end

  test "without a place a visitor is led to the front, and Karl is not" do
    Gazetteer.receive( "waiting.kml", kml( ZION ) )
    [ map_path, "/map?position=zion" ].each do |address|
      get address
      assert_redirected_to root_path
    end

    sign_in_as( users( :one ) )
    get map_path
    assert_response :success
  end

  test "each place is on the map, and in the list, which is whole, the latest first" do
    publish_places( *Array.new( 11 ) { |i| [ "Place #{ i }", i, i, "<TimeStamp><when>#{ 2010 + i }</when></TimeStamp>" ] } )

    get map_path
    assert_select "#map_marks a.mark[href^=?]", "/map?position=place-", 11
    assert_equal Array.new( 11 ) { |i| "Place #{ 10 - i }" }, css_select( "#places a > h2" ).map( &:text )
    assert_equal %w[ 2020 2019 ], css_select( "#places li > a time" ).first( 2 ).map( &:text )
    assert_select "a[href*='page=']", count: 0

    # an address of the time when there were several
    get map_path( page: 2 )
    assert_select "#places li", 11
  end

  test "a place's address is a position on the map, where it is told of, its mark open" do
    publish_places( *Array.new( 11 ) { |i| [ "Place #{ i }", i, i, "<TimeStamp><when>#{ 2010 + i }</when></TimeStamp><description>Number #{ i }</description>" ] }, folder: "Travels" )

    get "/map?position=place-0"
    assert_select "title", text: "Place 0"
    assert_select "turbo-frame#map_place .place[data-mark='mark_place-0']" do
      assert_select "h1", text: "Place 0"
      assert_select ".place_kind", text: "travel"
      assert_select "time[datetime='2010-01-01']", text: "2010"
      assert_select "h1 + .coordinates", text: "0°0′0″N 0°0′0″E"
      assert_select ".place_name + .place_facts > time", 1
      assert_select ".place_description", text: "Number 0"
      assert_select "a.place_close[href='/map']", 1
    end
    assert_select "#map_marks .mark.open", 1
    assert_select "#mark_place-0.open", 1
    assert_select "#places li", 11
  end

  test "the name and the pin of the place that is open close it, as its cross does, and those of the others open theirs" do
    publish_places( ZION, MOAB )

    get map_path
    assert_select "#places a[aria-expanded='false']", 2
    assert_select "[data-address]", 0
    get "/map?position=zion"

    assert_select "#mark_zion[href='/map'][data-address=?][data-turbo-frame='map_place']", "/map?position=zion", 1
    assert_select "#place_zion > a[href='/map'][data-address=?][aria-expanded='true'][data-turbo-frame='map_place']", "/map?position=zion", 1
    assert_select "#mark_moab[href=?]", "/map?position=moab", 1
    assert_select "#place_moab > a[href=?][aria-expanded='false']", "/map?position=moab", 1
    assert_select "[data-address]", 2
  end

  test "opened from the map, it comes alone" do
    publish_places( ZION )

    get "/map?position=zion", headers: { "Turbo-Frame" => "map_place" }

    assert_select "turbo-frame#map_place h1", text: "Zion"
    assert_select "#section_header, #nav", 0
  end

  test "what a file tells of a place can't act in the page" do
    publish_places( [ *ZION, "<description><![CDATA[<p onclick=\"alert( 1 )\">Red</p><script>alert( 2 )</script><a href=\"javascript:alert( 3 )\">rocks</a>]]></description>" ] )

    get "/map?position=zion"

    assert_select ".place_description p", text: "Red"
    assert_select ".place_description script, .place_description [onclick], .place_description [href^='javascript']", 0
  end

  test "a name in other letters is its own address" do
    publish_places( [ "東京", 35.6812, 139.7671 ] )

    get "/map?position=#{ ERB::Util.url_encode( "東京" ) }"

    assert_response :success
    assert_select "h1", text: "東京"
  end

  test "what isn't there, or isn't out, is a 404" do
    publish_places( ZION )
    Gazetteer.receive( "waiting.kml", kml( MOAB ) )

    [ "nothing", "moab", "ZION", [ "zion" ] ].each do |position|
      get map_path( position: position )
      assert_response :not_found, position.inspect
    end
  end

  test "an address kept from when a place had a page of its own leads to its position, and a position left empty to the map" do
    publish_places( ZION, [ "東京", 35.6812, 139.7671 ] )

    { "zion" => "Zion", ERB::Util.url_encode( "東京" ) => "東京" }.each do |identifier, name|
      get "/map/#{ identifier }"
      assert_response :moved_permanently
      assert_redirected_to "/map?position=#{ identifier }"
      follow_redirect!
      assert_select "h1", text: name
    end

    get map_path( position: "" )
    assert_response :success
    assert_select ".place", 0
  end

  test "the page stands still: its list is scrolled in its stead, and kept where it is, its controls are in a row, and it is asked for again when it is gone back to" do
    publish_places( ZION )

    get map_path

    assert_select "#map_page.beside > ol#places[data-controller='kept-scroll'][data-action='scroll->kept-scroll#keep']", 1
    assert_equal %w[ map_farther map_nearer ], css_select( "#map_view > #map_buttons button" ).map { |button| button[ "id" ] }
    assert_select "#map_box > #map_view + #map_credit", 1
    assert_select "meta[name='turbo-cache-control'][content='no-cache']", 1
  end

  test "Karl may look at the places of a file before they come out, and nobody else" do
    publish_places( ZION )
    gazetteer = Gazetteer.receive( "waiting.kml", kml( MOAB ) )

    get map_path( file: gazetteer.id )
    assert_equal [ "Zion" ], css_select( "#places a > h2" ).map( &:text )

    sign_in_as( users( :one ) )
    get map_path( file: gazetteer.id )
    assert_equal [ "Moab" ], css_select( "#places a > h2" ).map( &:text )
    get css_select( "#places li > a" ).first[ "href" ]
    assert_select "h1", text: "Moab"
    assert_select "a.place_close[href=?]", "/map?file=#{ gazetteer.id }", count: 1
    assert_select "#place_moab > a[href=?][data-address=?]", "/map?file=#{ gazetteer.id }", "/map?file=#{ gazetteer.id }&position=moab", count: 1
  end

  test "the ground is the one chosen, with who made it, and the names of the world only when they are asked for" do
    publish_places( ZION )
    { "drawing" => [ %w[ land lines ], "NASA EOSDIS GIBS, © OpenStreetMap contributors" ], "streets" => [ %w[ streets ], "© OpenStreetMap contributors" ], "satellite" => [ %w[ earth earth ], "NASA EOSDIS GIBS" ] }.each do |name, ( layers, credit )|
      { "hidden" => [], "shown" => ( name == "streets" ? [] : %w[ names ] ) }.each do |names, more|
        Setting.current.update!( choices: { map_ground: name, map_names: names } )
        get map_path
        assert_select "#map_view.#{ name }", 1
        assert_equal layers + more, ground[ "layers" ].map { |layer| layer[ "name" ] }
        assert_select "#map_credit", text: credit
      end
    end
  end

  test "without JavaScript the whole world is there, still" do
    publish_places( ZION )

    get map_path

    assert_select "#map_ground noscript", 1
    still = Nokogiri::HTML5.fragment( css_select( "#map_ground noscript" ).first.inner_html )
    assert_equal [ 16, 16 ], still.css( ".layer" ).map { |layer| layer.css( ".picture" ).size }
  end

  test "a pin is stuck at each place, those of the south in front of those of the north, and the list is next to the map, and to what is told under it" do
    publish_places( ZION, MOAB )
    get map_path
    assert_select "#map_page.beside > #map_and_place #mark_zion .pin", 1
    assert_select "#map_page.beside > #map_and_place > #map_box + turbo-frame#map_place", 1
    assert_select "#map_page.beside > #map_and_place + #places", 1
    assert_select ".mark .pin", 2
    zion, moab = [ "#mark_zion", "#mark_moab" ].map { |mark| css_select( mark ).first[ "style" ][ /--front: (\d+)/, 1 ].to_i }
    assert_operator moab, :<, zion
  end

  test "the map opens by itself with a place of the gallery's, which has its photographs, each of which opens in the stead of the map, unless the back end hides them" do
    get root_path
    assert_select "a#map", count: 0
    album = Album.create!( title: "Notre-Dame", published_at: 1.day.ago )
    draft = Album.create!( title: "not out" )
    place = Place.create!( origin: "gallery", name: "pont de l'Archevêché, Paris, France", identifier: "pont-de-l-archeveche-paris-france", latitude: 48.852, longitude: 2.352 )
    [ album, draft ].each { |one| place.sightings.create!( photo: photographed( one.photos.create!( position: 1, place: place.name, taken_at: Time.utc( 2019, 4, 15, 18 ) ) ), words: place.name ) }
    get root_path
    assert_select "a#map[href='/map']", count: 1
    get map_path
    assert_response :success
    get "/map?position=#{ place.identifier }"

    assert_select "h1", text: "pont de l’Archevêché, Paris, France"
    assert_select "#mark_#{ place.identifier } .mark_name", text: "pont de l’Archevêché"
    assert_select ".place_photos a", 1
    assert_select ".place_photos a[href='/map?position=#{ place.identifier }&photo=#{ album.photos.first.id }'][data-turbo-frame='map_photo'] img[alt='Notre-Dame'][loading='lazy']", count: 1
    assert_select ".place_albums", 0

    # an album is there as a whole
    [ album, draft ].each { |one| place.sightings.create!( album: one, words: place.name ) }
    get "/map?position=#{ place.identifier }"
    assert_equal [ [ "Notre-Dame", album_path( album ), "_top" ] ], css_select( ".place_albums a" ).map { |link| [ link.text, link[ "href" ], link[ "data-turbo-frame" ] ] }
    assert_select ".place_photos a", 1

    # and where it alone is, so are its photographs
    around = Place.create!( origin: "gallery", name: "Paris, France", identifier: "paris-france", latitude: 48.8589, longitude: 2.32 )
    place.sightings.of_albums.update_all( place_id: around.id )
    get "/map?position=paris-france"
    assert_select ".place_albums a", { text: "Notre-Dame", count: 1 }
    assert_select ".place_photos a[href='/map?position=paris-france&photo=#{ album.photos.first.id }'] img", count: 1
    assert_select ".place_photos a", 1

    Setting.current.update!( choices: { map_gallery: "hidden" } )
    get root_path
    assert_select "a#map", count: 0
    get map_path
    assert_redirected_to root_path
  end

  test "a photograph of the place that is open is in the stead of the map, whole, with a cross that closes it, and how long it is looked at is counted" do
    album = Album.create!( title: "Notre-Dame", published_at: 1.day.ago )
    place = Place.create!( origin: "gallery", name: "Paris, France", identifier: "paris-france", latitude: 48.8589, longitude: 2.32 )
    photo = photographed( album.photos.create!( position: 1, place: place.name, taken_at: Time.utc( 2019, 4, 15, 18 ) ) )
    place.sightings.create!( photo: photo, words: place.name )
    photo.image.analyze
    get "/map?position=paris-france"
    assert_select "#map_view > turbo-frame#map_photo[data-turbo-action='advance']", 1
    assert_select "#map_photo *", 0

    get "/map?position=paris-france&photo=#{ photo.id }"
    assert_response :success
    assert_select "#map_place h1", text: "Paris, France"
    assert_select "#map_photo > img[alt='Notre-Dame'][width][height][data-controller='dwell-tracker'][data-dwell-tracker-photo-id-value='#{ photo.id }']:not([loading])", 1
    assert_select "#map_photo > a#map_photo_close[href='/map?position=paris-france'][aria-label='close']", count: 1
    get "/map?position=paris-france&photo=#{ photo.id }", headers: { "Accept-Language" => "fr" }
    assert_select "#map_photo_close[aria-label='fermer']", 1

    # an admin's own looking isn't
    sign_in_as( users( :one ) )
    get "/map?position=paris-france&photo=#{ photo.id }"
    assert_select "#map_photo > img:not([data-controller])", 1
  end

  test "a photograph and the map that comes back are sent by themselves to the page that asks for them" do
    place = Place.create!( origin: "gallery", name: "Paris, France", identifier: "paris-france", latitude: 48.8589, longitude: 2.32 )
    photo = photographed( Album.create!( published_at: 1.day.ago ).photos.create!( position: 1, place: place.name ) )
    place.sightings.create!( photo: photo, words: place.name )

    { "/map?position=paris-france&photo=#{ photo.id }" => 1, "/map?position=paris-france" => 0 }.each do |address, count|
      get address, headers: { "Turbo-Frame" => "map_photo" }
      assert_response :success
      assert_select "turbo-frame#map_photo", 1
      assert_select "turbo-frame#map_photo img", count
      assert_select "#map_page, #places, nav", 0
    end
  end

  test "one that isn't out, that is of another place or that isn't there leaves its place with the map" do
    album = Album.create!( title: "Notre-Dame", published_at: 1.day.ago )
    paris, rome = { "Paris, France" => "paris-france", "Roma, Italia" => "roma-italia" }.map { |name, identifier| Place.create!( origin: "gallery", name: name, identifier: identifier, latitude: 45, longitude: 5 ) }
    hidden = photographed( Album.create!( title: "not out" ).photos.create!( position: 1, place: paris.name ) )
    elsewhere = photographed( album.photos.create!( position: 1, place: rome.name ) )
    paris.sightings.create!( photo: photographed( album.photos.create!( position: 2, place: paris.name ) ), words: paris.name )
    paris.sightings.create!( photo: hidden, words: paris.name )
    rome.sightings.create!( photo: elsewhere, words: rome.name )

    [ hidden.id, elsewhere.id, 0, "x" ].each do |id|
      get "/map?position=paris-france&photo=#{ id }"
      assert_response :success
      assert_select "#map_place h1", text: "Paris, France"
      assert_select "#map_photo *", 0
    end
    get "/map?photo=#{ elsewhere.id }"
    assert_response :success
    assert_select "#map_photo *", 0
  end

  test "every page there is answers, in every language" do
    publish_places( [ *ZION, "<TimeStamp><when>2019-07-14</when></TimeStamp>" ], folder: "Visits" )

    { "en" => %w[ visit 07.14.2019 ], "fr" => %w[ visite 14.07.2019 ], "de" => %w[ Besuch 14.07.2019 ], "ja" => %w[ 見学 2019.07.14 ] }.each do |language, ( kind, day )|
      [ "/map", "/map?position=zion" ].each do |address|
        get address, headers: { "Accept-Language" => language }
        assert_response :success, "#{ address } #{ language }"
        assert_no_match( /%\{|translation missing/i, response.body, "#{ address } #{ language }" )
        assert_equal [ kind, day ], [ ".place_kind", "time" ].map { |piece| css_select( piece ).first.text }, "#{ address } #{ language }"
      end
    end
  end
end

#	places_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
