require "test_helper"

class PinsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  # nobody is asked anything here: the index of the world is this one
  ASKED = %i[ search aim ].freeze

  setup do
    @asked = []
    asked = @asked
    @methods = ASKED.index_with { |name| Nominatim.instance_method( name ) }
    Nominatim.define_method( :search ) do |name|
      asked << name
      raise Nominatim::Silent, "too many questions" if name == "Silence"
      name == "Nowhere" ? [] : [ Nominatim::Found.new( id: "R1", names: [ name ], latitude: 1, longitude: 2, weight: 1, width: 1000 ) ]
    end
    Nominatim.define_method( :aim ) { |_found| [ 48.5, -2.25 ] }
  end

  teardown do
    @methods.each { |name, method| Nominatim.define_method( name, method ) }
  end

  def pinned( **attributes )
    Place.create!( { origin: "hand", name: "tour Eiffel", identifier: "tour-eiffel", latitude: 48.8584, longitude: 2.2945 }.merge( attributes ) )
  end

  # a photograph that is out, taken at a place
  def photographed( place )
    photo = Album.create!( published_at: 1.day.ago ).photos.build( position: 1, place: place.name )
    photo.image.attach( io: File.open( file_fixture( "sample.jpg" ) ), filename: "sample.jpg", content_type: "image/jpeg" )
    photo.save!
    Sighting.create!( place: place, photo: photo, words: place.name )
    photo
  end

  # a place of the gallery's
  def fetched( name = "France", **attributes )
    Place.create!( { origin: "gallery", name: name, identifier: name.parameterize }.merge( attributes ) ).tap { |place| photographed( place ) }
  end

  def stream( action, target )
    css_select( "turbo-stream[action='#{ action }'][target='#{ target }']" ).first
  end

  test "none of it is a visitor's" do
    place = pinned
    get backend_map_path
    assert_response :redirect
    get new_pin_path
    assert_response :redirect
    get pin_path( place.id )
    assert_response :redirect
    assert_no_difference -> { Place.count } do
      post pins_path, params: { place: { name: "here", spot: "1, 2" } }
      assert_response :redirect
      delete pin_path( place.id )
      assert_response :redirect
    end
    patch pin_path( place.id ), params: { place: { name: "elsewhere" } }
    assert_response :redirect
    assert_equal "tour Eiffel", place.reload.name
  end

  test "the back end has every pin, a form for the next, and one to stick in" do
    sign_in_as( users( :one ) )
    pinned
    fetched( latitude: 46.5, longitude: 2.4 )
    get backend_map_path
    assert_response :success
    assert_select "#map_page[data-controller=pin] #map_marks .mark", count: 2
    assert_select "#mark_tour-eiffel[href='#{ pin_path( Place.find_by!( identifier: "tour-eiffel" ).id ) }'][data-turbo-frame=map_place]"
    assert_select "#map_view.streets"
    assert_select "template .mark.open#mark_new", count: 1
    assert_select "turbo-frame#map_place .place[data-mark=mark_new] form[action='#{ pins_path }']" do
      assert_select "input[name='place[name]']"
      assert_select "input[name='place[days]']"
      assert_select "input[name='place[spot]'][data-pin-target=spot]"
      assert_select "textarea[name='place[description]']"
      assert_select "select[name='place[kind]'] option", count: PlaceFile::KINDS.length + 1
    end
    assert_select "#map_page > .field_hint", count: 0
    Setting.current.update!( choices: Setting.current.choices.merge( "map_gallery" => "hidden" ) )
    get backend_map_path
    assert_select "#map_page > .field_hint a[href='#{ settings_path }']"
  end

  test "a pin goes where the map was clicked" do
    sign_in_as( users( :one ) )
    assert_enqueued_with job: FetchPlacesJob do
      post pins_path, params: { place: { name: "tour Eiffel", kind: "visit", days: "07.14.2019-07.20.2019", spot: "48.858400, 2.294500" } }, as: :turbo_stream
    end
    assert_response :success
    assert_empty @asked
    place = Place.find_by!( identifier: "tour-eiffel" )
    assert_equal [ "hand", nil, "visit" ], [ place.origin, place.gazetteer, place.kind ]
    assert_equal [ 48.8584, 2.2945 ], place.whereabouts.map( &:to_f )
    assert_equal Date.new( 2019, 7, 14 )..Date.new( 2019, 7, 20 ), place.starts_on..place.ends_on
    assert stream( "remove", "mark_new" )
    assert_equal "mark_tour-eiffel", stream( "append", "map_marks" ).css( "a.mark" ).first[ "id" ]
    assert_match "is on the map.", stream( "update", "map_place" ).text.squish
    assert_equal "", stream( "update", "map_place" ).css( "input[name='place[name]']" ).first[ "value" ].to_s
    assert stream( "replace", "pins_lost" )
    get map_path
    assert_select "#mark_tour-eiffel"
  end

  test "without a position, the place is looked for by its name" do
    sign_in_as( users( :one ) )
    post pins_path, params: { place: { name: "Dinan, Bretagne, France", kind: "", days: "", spot: "" } }
    assert_redirected_to backend_map_path
    assert_equal [ "Dinan, Bretagne, France" ], @asked
    place = Place.find_by!( identifier: "dinan-bretagne-france" )
    assert_equal [ 48.5, -2.25 ], place.whereabouts.map( &:to_f )
    assert_nil place.kind
    assert_nil place.starts_on
  end

  test "what can't be stuck in is said, and the form is kept as it was written" do
    sign_in_as( users( :one ) )
    assert_no_difference -> { Place.count } do
      { { name: "", spot: "1, 2" } => "Name can't be blank", { name: "Nowhere", spot: "" } => "It has no position", { name: "Silence", spot: "" } => "It has no position", { name: "here", spot: "48.8584" } => "It has no position",
        { name: "here", spot: "91, 2" } => "It has no position", { name: "here", spot: "1, 2", days: "soon" } => "Days aren’t a date, or two" }.each do |written, answer|
        post pins_path, params: { place: written }, as: :turbo_stream
        assert_response :unprocessable_entity
        assert_equal "text/html", response.media_type
        assert_select "turbo-frame#map_place .place[data-mark=mark_new]" do
          assert_select ".errors li", text: /\A#{ Regexp.escape( answer ) }/, count: 1
          written.each { |field, value| assert_equal value, css_select( "input[name='place[#{ field }]']" ).first[ "value" ].to_s }
        end
      end
    end
  end

  test "one put in by hand is changed by hand, its address with its name" do
    sign_in_as( users( :one ) )
    place = pinned( starts_on: "2019-07-01", ends_on: "2019-07-31" )
    pinned( name: "arc de Triomphe", identifier: "arc-de-triomphe" )
    get pin_path( place.id )
    assert_select "turbo-frame#map_place .place[data-mark=mark_tour-eiffel]" do
      assert_select "input[name='place[days]'][value='07.2019']"
      assert_select "input[name='place[spot]'][value='48.8584, 2.2945']"
    end
    assert_select "form[action='#{ pin_path( place.id ) }'] input[name=_method][value=delete]", count: 1
    patch pin_path( place.id ), params: { place: { name: "arc de Triomphe", spot: "48.8738, 2.295", days: "07.2019", kind: "" } }, as: :turbo_stream
    assert_response :success
    assert_equal [ "arc-de-triomphe-2", "2019-07-01", "2019-07-31" ], [ place.reload.identifier, place.starts_on.iso8601, place.ends_on.iso8601 ]
    assert stream( "remove", "mark_tour-eiffel" )
    assert_equal "mark_arc-de-triomphe-2", stream( "append", "map_marks" ).css( "a.mark" ).first[ "id" ]
    # and the same name again is the same address
    patch pin_path( place.id ), params: { place: { name: "arc de Triomphe", spot: "48.8738, 2.295" } }, as: :turbo_stream
    assert_equal "arc-de-triomphe-2", place.reload.identifier
  end

  test "one put in by hand is taken out, and the photographs it had are looked for again" do
    sign_in_as( users( :one ) )
    place = pinned
    photo = photographed( place )
    assert_enqueued_with job: FetchPlacesJob do
      delete pin_path( place.id ), as: :turbo_stream
    end
    assert_response :success
    assert_not Place.exists?( place.id )
    assert_nil Sighting.find_by( photo: photo )
    assert stream( "remove", "mark_tour-eiffel" )
    assert_nil stream( "append", "map_marks" )
    assert_match "is out of the map.", stream( "update", "map_place" ).text.squish
  end

  test "one of the gallery's may be moved, or be out of the map, and is called what its photographs say" do
    sign_in_as( users( :one ) )
    place = fetched( latitude: 46.5, longitude: 2.4, starts_on: "2018-05-19", ends_on: "2018-08-01" )
    get pin_path( place.id )
    assert_select "h1", text: "France"
    assert_select "time", text: "05.19.2018-08.01.2018"
    assert_select "input[name='place[name]']", count: 0
    assert_select "input[name='place[days]']", count: 0
    assert_select "input[name=_method][value=delete]", count: 0
    patch pin_path( place.id ), params: { place: { name: "Belgique", days: "2020", spot: "47, 3", kind: "" } }, as: :turbo_stream
    assert_response :success
    assert_equal [ "France", "france", 47, 3, "2018-05-19" ], [ place.reload.name, place.identifier, *place.whereabouts, place.starts_on.iso8601 ]
    assert_empty @asked
    patch pin_path( place.id ), params: { place: { spot: "" } }, as: :turbo_stream
    assert_response :success
    assert_predicate place.reload, :lost?
    assert_nil stream( "append", "map_marks" )
    assert_equal pin_path( place.id ), stream( "replace", "pins_lost" ).css( "a[data-turbo-frame=map_place]" ).first[ "href" ]
    delete pin_path( place.id )
    assert_response :forbidden
    assert Place.exists?( place.id )
  end

  test "a place is described, and visitors read it as it was written" do
    sign_in_as( users( :one ) )
    post pins_path, params: { place: { name: "tour Eiffel, Paris", spot: "48.8584, 2.2945", description: "A tower.\r\n\r\nOf iron<script>alert( 1 )</script>" } }, as: :turbo_stream
    place = Place.find_by!( identifier: "tour-eiffel-paris" )
    get map_path( position: place )
    assert_equal [ "A tower.", "Of iron" ], css_select( ".place_description p" ).map { |paragraph| paragraph.text.delete_suffix( "alert( 1 )" ) }
    assert_select ".place_description script", count: 0
    patch pin_path( place.id ), params: { place: { description: " " } }, as: :turbo_stream
    get map_path( position: place )
    assert_select ".place_description", count: 0
  end

  test "one of the gallery's that is described is Karl's own from then on, whatever becomes of its photographs" do
    sign_in_as( users( :one ) )
    place = fetched( latitude: 46.5, longitude: 2.4, starts_on: "2018-05-19", ends_on: "2018-08-01" )
    get pin_path( place.id )
    assert_select "textarea[name='place[description]']", text: ""
    assert_select ".field_hint", text: /whatever becomes of its photographs/
    patch pin_path( place.id ), params: { place: { description: "", spot: "47, 3" } }, as: :turbo_stream
    assert_equal [ "gallery", nil ], [ place.reload.origin, place.description ]

    patch pin_path( place.id ), params: { place: { description: "Where I live.", spot: "47, 3", kind: "" } }, as: :turbo_stream
    assert_response :success
    assert_empty @asked
    assert_equal [ "hand", "France", "france", 47, 3, "2018-05-19", "2018-08-01", 1 ], [ place.reload.origin, place.name, place.identifier, *place.whereabouts, place.starts_on.iso8601, place.ends_on.iso8601, place.photos.count ]

    Photo.destroy_all
    GalleryPlaces.new.fetch
    get map_path( position: place )
    assert_select ".place h1", text: "France"
    assert_select ".place_description", text: "Where I live."
    get pin_path( place.id )
    assert_select "input[name='place[name]'][value=France]"
    assert_select "input[name='place[days]'][value='05.19.2018-08.01.2018']"
    assert_select "textarea[name='place[description]']", text: "Where I live."
    assert_select "input[name=_method][value=delete]", count: 1
  end

  test "one of the gallery's that is nowhere needs a position to be described" do
    sign_in_as( users( :one ) )
    place = fetched( "Nowhere" )
    patch pin_path( place.id ), params: { place: { description: "Somewhere.", spot: "" } }, as: :turbo_stream
    assert_response :unprocessable_entity
    assert_select ".errors li", text: /\AIt has no position/, count: 1
    assert_select "textarea[name='place[description]']", text: "Somewhere."
    assert_equal "gallery", place.reload.origin
    patch pin_path( place.id ), params: { place: { name: "Here", days: "2020", description: "Somewhere.", spot: "1, 2" } }, as: :turbo_stream
    assert_response :success
    assert_equal [ "hand", "Here", "here", "2020-01-01", "Somewhere." ], [ place.reload.origin, place.name, place.identifier, place.starts_on.iso8601, place.description ]
  end

  test "one that a file tells of is changed in the file" do
    sign_in_as( users( :one ) )
    publish_places( [ "Zion", 37.2982, -113.0263 ] )
    place = Place.find_by!( name: "Zion" )
    get pin_path( place.id )
    assert_response :success
    assert_select "turbo-frame#map_place form", count: 0
    assert_select ".field_hint", text: /#{ Regexp.escape( place.gazetteer.file_name ) }/
    patch pin_path( place.id ), params: { place: { spot: "1, 2" } }
    assert_response :forbidden
    delete pin_path( place.id )
    assert_response :forbidden
  end

  test "the photographs of a place are a visitor's too, unless the gallery's places are hidden" do
    place = pinned
    photo = photographed( place )
    get place_path( place )
    assert_select ".place_photos a[href='#{ place_photo_path( place, photo ) }']", count: 1
    get place_photo_path( place, photo )
    assert_select "#map_photo img", count: 1
    Setting.current.update!( choices: Setting.current.choices.merge( "map_gallery" => "hidden" ) )
    get place_path( place )
    assert_response :success
    assert_select ".place_photos", count: 0
    get place_photo_path( place, photo )
    assert_response :success
    assert_select "#map_photo img", count: 0
  end

  test "in the back end, the photographs of a place lead to their albums" do
    sign_in_as( users( :one ) )
    place = pinned
    photo = photographed( place )
    get pin_path( place.id )
    assert_select ".place_photos a[href='#{ album_path( photo.album ) }'][data-turbo-frame='_top']", count: 1
  end
end

#	pins_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
