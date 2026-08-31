require "test_helper"

# the map's places that come from the gallery's photographs. OpenStreetMap isn't asked anything here: its answers are written below, as it gave them on 25 December 2026
class GalleryPlacesTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  # what it knows: the names of a place, where it is, how well known it is, and how wide
  class Index
    attr_reader :asked, :towns_asked

    def initialize( places, towns = {}, outlines = nil )
      @places, @towns, @outlines, @asked, @towns_asked = places, towns, outlines, [], []
    end

    def search( name )
      @asked << name
      raise Nominatim::Silent, "no answer" if @places == :silent
      Array( @places[ name ] ).map { |names, latitude, longitude, weight, width| Nominatim::Found.new( names: Array( names ), latitude: latitude, longitude: longitude, weight: weight || 0.5, width: width || 10_000 ) }
    end

    # what is as wide as a country is aimed at elsewhere than where its name is written
    def aim( found )
      raise Nominatim::Silent, "no answer" if @outlines == :silent
      ( @outlines || {} ).fetch( found.names.first, found.position )
    end

    def town( latitude, longitude )
      @towns_asked << [ latitude.to_f, longitude.to_f ]
      raise Nominatim::Silent, "no answer" if @towns == :silent
      name, *position = @towns[ [ latitude.to_f, longitude.to_f ] ]
      [ name, Nominatim::Found.new( names: [ name.split( "," ).first ], latitude: position[ 0 ], longitude: position[ 1 ], weight: 0.5, width: 10_000 ) ] if name
    end
  end

  PARIS = { "Paris, France" => [ [ "Paris", 48.8589, 2.32, 0.897 ], [ "Paris", 48.8535, 2.3484, 0.897 ] ] }.freeze

  setup do
    @album = Album.create!( title: "out", published_at: 1.day.ago )
  end

  def photo( place, album: @album, **attributes )
    @position = @position.to_i + 1
    album.photos.create!( position: @position, place: place, **attributes )
  end

  def fetch( places, towns = {}, outlines = nil )
    Index.new( places, towns, outlines ).tap { |index| GalleryPlaces.new( index ).fetch }
  end

  test "the places are fetched as soon as the site runs" do
    assert_enqueued_with( job: FetchPlacesJob ) { SolidQueue::Supervisor.lifecycle_hooks[ :start ].first.call }
  end

  test "a photograph's place is on the map, once, dated by those that were taken there" do
    photo( "Paris, France", taken_at: Time.utc( 2024, 3, 5, 12 ) )
    photo( "Paris, France", taken_at: Time.utc( 2023, 1, 2, 12 ) )
    photo( "Paris, France" )

    index = fetch( PARIS )

    place = Place.published.sole
    assert_equal [ "gallery", "Paris, France", "Paris", "paris-france" ], [ place.origin, place.name, place.label, place.identifier ]
    assert_equal [ 48.8589, 2.32 ], place.whereabouts
    assert_equal [ Date.new( 2023, 1, 2 ), Date.new( 2024, 3, 5 ) ], [ place.starts_on, place.ends_on ]
    assert_equal 3, place.photos.count
    assert_equal [ "Paris, France" ], index.asked
  end

  test "where a place is is asked once" do
    photo( "Paris, France" )
    fetch( PARIS )
    photo( "Paris, France", taken_at: Time.utc( 2025, 1, 1, 12 ) )

    index = fetch( PARIS )

    assert_empty index.asked
    assert_equal [ 2, Date.new( 2025, 1, 1 ) ], Place.sole.then { |place| [ place.photos.count, place.ends_on ] }
  end

  test "the words are asked whole, then without the region, then by the proper name alone, then for the place around" do
    photo( "stazione di Roma Termini, Roma, Italia" )
    index = fetch( { "Roma Termini, Roma, Italia" => [ [ "Roma Termini", 41.901, 12.502 ] ] } )
    assert_equal [ "stazione di Roma Termini, Roma, Italia", "stazione di Roma Termini, Italia", "stazione di Roma Termini", "Roma Termini, Roma, Italia" ], index.asked
    assert_equal "stazione di Roma Termini, Roma, Italia", Place.sole.name

    photo( "Vernes, Arrigas, Cévennes, France" )
    index = fetch( { "Vernes, Arrigas, France" => [ [ "Vernes", 43.997, 3.496 ] ] } )
    assert_equal [ "Vernes, Arrigas, Cévennes, France", "Vernes, Arrigas, France" ], index.asked

    photo( "sky, Tyrrhenian Sea, Europe" )
    index = fetch( { "Tyrrhenian Sea" => [ [ [ "Mar Tirreno", "Tyrrhenian Sea" ], 40.0, 12.0 ] ] } )
    assert_equal [ "Tyrrhenian Sea, Europe", "Tyrrhenian Sea" ], index.asked
    assert_equal "Tyrrhenian Sea, Europe", Place.last.name
  end

  test "of several places of one name, the one that is meant is the closest to the others" do
    photo( "Saint-Aubin, France" )
    photo( "Vinantes, Île-de-France, France" )

    fetch( { "Saint-Aubin, France" => [ [ "Saint-Aubin", 47.031, 5.336, 0.592 ], [ "Saint-Aubin", 44.402, 0.857, 0.576 ], [ "Saint-Aubin", 48.713, 2.140, 0.575 ] ], "Vinantes, Île-de-France, France" => [ [ "Vinantes", 49.010, 2.735 ] ] } )

    assert_equal [ 48.713, 2.140 ], Place.find_by!( name: "Saint-Aubin, France" ).whereabouts
  end

  ROMA = { "Roma, Italia" => [ [ "Roma", 41.893, 12.483 ] ], "ponte Umberto I, Roma, Italia" => [ [ "ponte Umberto I", 41.902, 12.471 ] ], "Firenze, Italia" => [ [ "Firenze", 43.7698, 11.2556 ] ] }.freeze

  # the albums that are at each place as a whole
  def albums
    Place.published.to_h { |place| [ place.name, place.albums_published.map( &:title ) ] }
  end

  test "an album is on the map as a whole, where most of its photographs were taken, and its place is dated by it" do
    photo( "ponte Umberto I, Roma, Italia", taken_at: Time.utc( 2024, 5, 26, 12 ) )
    2.times { |i| photo( "Roma, Italia", taken_at: Time.utc( 2024, 5, 22 + i, 12 ) ) }
    photo( "Firenze, Italia", taken_at: Time.utc( 2024, 5, 28, 12 ) )
    @album.refresh_captured_period!

    index = fetch( ROMA )

    assert_equal 1, index.asked.count( "Roma, Italia" )
    assert_equal( { "Roma, Italia" => [ "out" ], "ponte Umberto I, Roma, Italia" => [], "Firenze, Italia" => [] }, albums )
    assert_equal [ Date.new( 2024, 5, 22 ), Date.new( 2024, 5, 28 ) ], Place.find_by!( name: "Roma, Italia" ).then { |place| [ place.starts_on, place.ends_on ] }
    assert_equal 2, Place.find_by!( name: "Roma, Italia" ).photos.count
    assert_empty fetch( {} ).asked
  end

  test "an album is on the map where none of its photographs is alone, when it is written so or when they are around it" do
    photo( "Roma, Italia" )
    photo( "Firenze, Italia" )
    fetch( ROMA.merge( "Italia" => [ [ "Italia", 42.6, 12.6 ] ] ) )
    assert_equal( { "Italia" => [ "out" ], "Roma, Italia" => [], "Firenze, Italia" => [] }, albums )

    @album.update!( location: "Paris, France" )
    fetch( PARIS )
    assert_equal( { "Paris, France" => [ "out" ], "Roma, Italia" => [], "Firenze, Italia" => [] }, albums )
  end

  test "an album follows its photographs, and one that has a single photograph, or isn't out, or is deleted, isn't on the map as a whole" do
    draft = Album.create!( title: "draft" )
    2.times { photo( "Paris, France", album: draft ) }
    first, second = Array.new( 2 ) { photo( "Roma, Italia" ) }
    fetch( ROMA )
    assert_equal( { "Roma, Italia" => [ "out" ] }, albums )

    [ first, second ].each { |photo| photo.update!( place: "Firenze, Italia" ) }
    fetch( ROMA )
    assert_equal( { "Firenze, Italia" => [ "out" ] }, albums )

    second.destroy!
    fetch( {} )
    assert_equal( { "Firenze, Italia" => [] }, albums )

    photo( "Firenze, Italia" )
    fetch( {} )
    assert_equal 1, Sighting.of_albums.count
    @album.destroy!
    assert_empty Sighting.all
    assert_empty Place.published
  end

  test "a much better known one is meant wherever it is, and one of another name never" do
    photo( "Gafanha da Nazaré, Portugal" )
    photo( "Espinho, Portugal" )
    photo( "Bez, Cévennes, France" )

    fetch( { "Gafanha da Nazaré, Portugal" => [ [ "Gafanha da Nazaré", 40.638, -8.714 ] ], "Espinho, Portugal" => [ [ "Espinho", 41.008, -8.639, 0.511 ], [ "Espinho", 40.420, -8.300, 0.288 ] ],
             "Bez, Cévennes, France" => [ [ "Naver Labs Europe", 45.2, 5.8 ] ], "Bez, France" => [ [ "Bez", 43.972, 3.529, 0.133 ], [ "Le Bez", 43.608, 2.476, 0.549 ] ] } )

    assert_equal [ 41.008, -8.639 ], Place.find_by!( name: "Espinho, Portugal" ).whereabouts
    assert_equal [ 43.972, 3.529 ], Place.find_by!( name: "Bez, Cévennes, France" ).whereabouts
  end

  test "two names of one place are one place, called as most of its photographs call it" do
    2.times { photo( "Pléneuf-Val-André, Bretagne, France" ) }
    photo( "Pléneuf-Val-André, France" )

    fetch( { "Pléneuf-Val-André, Bretagne, France" => [ [ "Pléneuf-Val-André", 48.585, -2.530 ] ], "Pléneuf-Val-André, France" => [ [ "Pléneuf-Val-André", 48.586, -2.531 ] ] } )

    assert_equal [ "Pléneuf-Val-André, Bretagne, France", 3 ], Place.sole.then { |place| [ place.name, place.photos.count ] }
  end

  test "a photograph with a position and no words is at its town, and its exact spot is nowhere on the map" do
    photo( nil, latitude: 43.773101, longitude: 11.256002 )
    photo( nil, latitude: 43.773102, longitude: 11.256003 )

    index = fetch( {}, { [ 43.773, 11.256 ] => [ "Firenze, Italia", 43.7698, 11.2556 ] } )

    assert_equal [ [ 43.773, 11.256 ] ], index.towns_asked
    assert_equal [ "Firenze, Italia", [ 43.7698, 11.2556 ] ], Place.sole.then { |place| [ place.name, place.whereabouts ] }
    assert_empty fetch( {}, {} ).towns_asked
  end

  test "a photograph is where its own words say, or else where its file does, or else where its album is" do
    @album.update!( location: "Paris, France" )
    photo( "Roma, Italia", latitude: 43.773, longitude: 11.256, place_overridden: true )
    photo( "", latitude: 43.773, longitude: 11.256 )
    photo( nil )

    index = fetch( PARIS.merge( "Roma, Italia" => [ [ "Roma", 41.893, 12.483 ] ] ), { [ 43.773, 11.256 ] => [ "Firenze, Italia", 43.7698, 11.2556 ] } )

    assert_equal [ [ 43.773, 11.256 ] ], index.towns_asked
    assert_equal( { "Roma, Italia" => 1, "Firenze, Italia" => 1, "Paris, France" => 1 }, Place.published.to_h { |place| [ place.name, place.photos.count ] } )
    assert_equal( [ [], [] ], fetch( {} ).then { |again| [ again.asked, again.towns_asked ] } )
    assert_equal 3, Sighting.of_photos.count
  end

  test "a photograph that its file alone tells of says where it is itself, as its place is called" do
    @album.update!( location: "Paris, France" )
    told = photo( "Lamballe, Bretagne, France" )
    untold = photo( nil, latitude: 48.47, longitude: -2.51 )
    # as PhotoGeocodeJob leaves it when it has just come in
    new = photo( "Lamballe-Armor, France", latitude: 48.47, longitude: -2.51 )
    alone = photo( nil, latitude: 43.773, longitude: 11.256 )
    silenced = photo( nil, latitude: 43.773, longitude: 11.256, place_overridden: true )
    adrift = photo( nil )
    photos = [ told, untold, new, alone, silenced, adrift ]

    fetch( PARIS.merge( "Lamballe, Bretagne, France" => [ [ "Lamballe", 48.465, -2.51 ] ] ), { [ 48.47, -2.51 ] => [ "Lamballe-Armor, France", 48.484, -2.524 ], [ 43.773, 11.256 ] => [ "Firenze, Italia", 43.7698, 11.2556 ] } )

    says = [ "Lamballe, Bretagne, France", "Lamballe, Bretagne, France", "Lamballe, Bretagne, France", "Firenze, Italia", nil, nil ]
    assert_equal says, photos.map { |photo| photo.reload.place }
    assert_equal [ silenced ], photos.select( &:place_overridden? )
    assert_equal( { "Lamballe, Bretagne, France" => 3, "Firenze, Italia" => 2, "Paris, France" => 1 }, Place.published.to_h { |place| [ place.name, place.photos.count ] } )

    # and nothing more is asked, nor changed
    assert_no_enqueued_jobs { assert_equal( [ [], [] ], fetch( {} ).then { |again| [ again.asked, again.towns_asked ] } ) }
    assert_equal says, photos.map { |photo| photo.reload.place }
  end

  test "a photograph keeps its words when Karl's own pin takes the place of its own" do
    photo = photo( nil, latitude: 43.773, longitude: 11.256 )
    fetch( {}, { [ 43.773, 11.256 ] => [ "Firenze, Italia", 43.7698, 11.2556 ] } )
    Place.create!( origin: "hand", name: "Firenze", identifier: "firenze", latitude: 43.77, longitude: 11.25 )

    fetch( {} )

    assert_equal [ "hand", "Firenze, Italia" ], [ Place.published.sole.origin, photo.reload.place ]
  end

  test "a photograph whose position changes is looked for again, and says so" do
    photo = photo( nil, latitude: 43.773, longitude: 11.256 )
    fetch( {}, { [ 43.773, 11.256 ] => [ "Firenze, Italia", 43.7698, 11.2556 ] } )

    photo.reload.update!( latitude: 41.9, longitude: 12.5 )
    assert_empty Sighting.all
    fetch( {}, { [ 41.9, 12.5 ] => [ "Roma, Italia", 41.893, 12.483 ] } )

    assert_equal [ [ "Roma, Italia" ], "Roma, Italia" ], [ Place.pluck( :name ), photo.reload.place ]
  end

  test "a photograph whose file is read while its place is looked for is left to the next time" do
    @album.update!( location: "Paris, France" )
    photo = photo( nil )
    index = Index.new( PARIS )
    index.define_singleton_method( :search ) { |name| Photo.find( photo.id ).update!( latitude: 43.773, longitude: 11.256 ) ; super( name ) }

    GalleryPlaces.new( index ).fetch
    assert_empty Place.all
    fetch( PARIS, { [ 43.773, 11.256 ] => [ "Firenze, Italia", 43.7698, 11.2556 ] } )

    assert_equal [ "Firenze, Italia" ], Place.pluck( :name )
  end

  test "a photograph follows its album's words when they change, and is nowhere once there are none" do
    @album.update!( location: "Paris, France" )
    photo( nil )
    fetch( PARIS )

    @album.update!( location: "Roma, Italia" )
    fetch( { "Roma, Italia" => [ [ "Roma", 41.893, 12.483 ] ] } )
    assert_equal [ "Roma, Italia" ], Place.pluck( :name )

    @album.update!( location: "" )
    fetch( {} )
    assert_empty Place.all
  end

  test "where there is no town, the album's words are left, once that is known for sure" do
    @album.update!( location: "Tyrrhenian Sea" )
    photo( nil, latitude: 40.1, longitude: 12.1 )
    sea = { "Tyrrhenian Sea" => [ [ "Tyrrhenian Sea", 40.0, 12.0 ] ] }

    fetch( sea, :silent )
    assert_empty Place.all
    fetch( sea )
    assert_equal [ "Tyrrhenian Sea" ], Place.published.pluck( :name )
    assert_empty fetch( sea ).towns_asked

    @album.update!( location: "Paris, France" )
    fetch( PARIS )
    assert_equal [ "Paris, France" ], Place.published.pluck( :name )
  end

  test "a town only positions tell of is the one the gallery has words for, though they are fewer, and no other place in it" do
    photo( "Lamballe, Bretagne, France" )
    2.times { photo( nil, latitude: 48.47, longitude: -2.51 ) }
    photo( "Roma Termini, Roma, Italia" )
    photo( nil, latitude: 41.9, longitude: 12.5 )

    fetch( { "Lamballe, Bretagne, France" => [ [ "Lamballe", 48.465, -2.51 ] ], "Roma Termini, Roma, Italia" => [ [ "Roma Termini", 41.901, 12.502 ] ] },
           { [ 48.47, -2.51 ] => [ "Lamballe-Armor, France", 48.484, -2.524 ], [ 41.9, 12.5 ] => [ "Roma, Italia", 41.893, 12.483 ] } )

    assert_equal( { "Lamballe, Bretagne, France" => 3, "Roma Termini, Roma, Italia" => 1, "Roma, Italia" => 1 }, Place.published.to_h { |place| [ place.name, place.photos.count ] } )
  end

  test "a place nobody finds waits for Karl's hand, out of the visitors' sight" do
    photo( "somewhere else" )
    photo( "Atlantis, Ocean" )

    fetch( {} )

    assert_empty Place.published
    assert_equal [ "Atlantis, Ocean", "somewhere else" ], Place.standing.pluck( :name ).sort
    assert_empty fetch( {} ).asked
  end

  test "a pin goes where the outline of its place tells, not where its name is written, and is asked for again when that isn't answered" do
    photo( "France" )
    france = { "France" => [ [ "France", 46.603, 1.888, 0.978, 20_000_000 ] ] }

    fetch( france, {}, :silent )
    assert_empty Place.all
    fetch( france, {}, { "France" => [ 46.486, 2.401 ] } )
    assert_equal [ 46.486, 2.401 ], Place.published.sole.whereabouts
  end

  test "what a file tells of too, or Karl's hand, has one pin, with the photographs" do
    photo( "Sète, France" )
    sete = { "Sète, France" => [ [ "Sète", 43.401, 3.696 ] ] }
    fetch( sete )
    assert_equal "gallery", Place.sole.origin

    hand = Place.create!( origin: "hand", name: "Sète", identifier: "sete", latitude: 43.4, longitude: 3.69 )
    fetch( {} )
    assert_equal [ hand ], Place.all.to_a
    assert_equal 1, hand.photos.count

    photo( "Sète", taken_at: Time.utc( 2018, 4, 27, 12 ) )
    fetch( { "Sète" => [ [ "Sète", 43.401, 3.696 ] ] } )
    assert_equal [ hand ], Place.all.to_a
    assert_equal 2, hand.photos.count
    assert_nil hand.reload.starts_on
  end

  test "a place that is Karl's own by now stays when its photographs are gone, and has those that are taken there afterwards" do
    first = photo( "Paris, France", taken_at: Time.utc( 2018, 4, 27, 12 ) )
    located = photo( nil, latitude: 48.86, longitude: 2.35 )
    fetch( PARIS, { [ 48.86, 2.35 ] => [ "Paris, France", 48.8535, 2.3484 ] } )
    place = Place.sole
    place.update!( origin: "hand", description: "Where the light is." )
    fetch( {} )
    assert_equal [ "Paris, France", 2, Date.new( 2018, 4, 27 ) ], [ located.reload.place, place.photos.count, place.reload.starts_on ]

    [ first, located ].each( &:destroy! )
    fetch( {} )
    assert_equal [ place ], Place.published.to_a

    photo( "Paris, Île-de-France, France" )
    fetch( { "Paris, Île-de-France, France" => PARIS.values.first } )
    assert_equal [ [ place ], 1 ], [ Place.all.to_a, place.photos.count ]

    @album.destroy!
    fetch( {} )
    Setting.current.update!( choices: { map_gallery: "hidden" } )
    assert_equal [ place ], Place.published.to_a
  end

  test "a photograph whose words change, or that is deleted, leaves its place, and an empty place is gone" do
    first = photo( "Paris, France" )
    fetch( PARIS )
    first.update!( place: "Roma, Italia" )
    fetch( { "Roma, Italia" => [ [ "Roma", 41.893, 12.483 ] ] } )
    assert_equal [ "Roma, Italia" ], Place.pluck( :name )

    first.destroy!
    fetch( {} )
    assert_empty Place.all
  end

  test "an album that isn't out tells the map nothing, and one that is taken back takes its places with it at once" do
    draft = Album.create!( title: "draft" )
    photo( "Roma, Italia", album: draft )
    photo( "Paris, France" )
    index = fetch( PARIS )
    assert_equal [ "Paris, France" ], index.asked
    assert_equal 1, Place.published.count

    @album.update!( published_at: nil )
    assert_empty Place.published
  end

  test "the gallery's places are for everyone, unless the back end hides them" do
    photo( "Paris, France" )
    fetch( PARIS )
    assert_equal 1, Place.published.count

    Setting.current.update!( choices: { map_gallery: "hidden" } )

    assert_empty Place.published
    assert_equal 1, Place.standing.count
  end

  test "each place is on the map as soon as it is found, and stays there when the fetching is cut short" do
    2.times { photo( "Paris, France" ) }
    photo( "Roma, Italia" )
    index = Index.new( PARIS )
    index.define_singleton_method( :search ) { |name| name == "Paris, France" ? super( name ) : raise( Interrupt ) }

    assert_raises( Interrupt ) { GalleryPlaces.new( index ).fetch }

    assert_equal [ "Paris, France" ], Place.published.pluck( :name )
    assert_equal [ "Roma, Italia" ], fetch( { "Roma, Italia" => [ [ "Roma", 41.893, 12.483 ] ] } ).asked
    assert_equal 2, Place.published.count
  end

  test "when OpenStreetMap doesn't answer, it is asked again the next time" do
    photo( "Paris, France" )
    fetch( :silent )
    assert_empty Place.all
    fetch( PARIS )
    assert_equal 1, Place.count
  end

  test "the map is told when where or when a photograph was taken changes, and when an album comes out or is somewhere else" do
    one = photo( "Paris, France" )
    assert_enqueued_with( job: FetchPlacesJob ) { one.update!( place: "Roma, Italia" ) }
    assert_enqueued_with( job: FetchPlacesJob ) { @album.update!( published_at: nil ) }
    assert_enqueued_with( job: FetchPlacesJob ) { @album.update!( location: "Paris, France" ) }
    assert_no_enqueued_jobs( only: FetchPlacesJob ) { @album.update!( title: "another title" ) }
    assert_no_enqueued_jobs( only: FetchPlacesJob ) { one.update!( title: "a title" ) }
    assert_no_enqueued_jobs( only: FetchPlacesJob ) { one.record_dwell!( 3 ) }
    assert_enqueued_with( job: FetchPlacesJob ) { one.destroy! }
  end
end

#	gallery_places_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
