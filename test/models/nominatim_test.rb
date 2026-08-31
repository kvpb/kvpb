require "test_helper"

class NominatimTest < ActiveSupport::TestCase
  # as it answers, but for what isn't read
  ROMA = { "osm_type" => "node", "osm_id" => 1, "name" => "Roma Termini", "lat" => "41.9010", "lon" => "12.5020", "importance" => 0.496, "boundingbox" => [ "41.8990", "41.9030", "12.5000", "12.5040" ], "namedetails" => { "name" => "Roma Termini", "name:fr" => "Gare de Rome-Termini", "alt_name" => "Termini;Stazione Termini" } }.freeze
  FIRENZE = { "osm_type" => "relation", "osm_id" => 42_602, "name" => "Firenze", "lat" => "43.7697955", "lon" => "11.2556404", "boundingbox" => [ "43.7258716", "43.8354631", "11.1497598", "11.3389044" ], "address" => { "city" => "Firenze", "county" => "Firenze", "state" => "Toscana", "country" => "Italia" } }.freeze

  # an index that is asked nothing, and answers what it is given
  def nominatim( answer )
    questions = []
    index = Nominatim.new
    index.define_singleton_method( :ask ) { |path, **question| questions << [ path, question ] && answer }
    [ index, questions ]
  end

  test "a place is found with all of its names, where it is and how wide it is" do
    index, questions = nominatim( [ ROMA ] )
    found = index.search( "Roma Termini, Italia" ).sole
    assert_equal [ [ "/search", { q: "Roma Termini, Italia", limit: 10, namedetails: 1 } ] ], questions
    assert_equal [ "Roma Termini", "Gare de Rome-Termini", "Termini", "Stazione Termini" ], found.names
    assert_equal [ [ 41.901, 12.502 ], 0.496 ], [ found.position, found.weight ]
    assert_in_delta 555, found.width, 15
  end

  test "it is called by a name that holds one of its own, whatever the accents and the capitals, and by no other" do
    found = nominatim( [ ROMA ] ).first.search( "" ).sole
    [ "Roma Termini", "stazione di Roma Termini", "ROMA TERMINI", "gare de rome-termini" ].each { |name| assert found.called?( name ), name }
    [ "Roma Tiburtina", "Napoli" ].each { |name| assert_not found.called?( name ), name }
    assert found.called_exactly?( "Stazione Termini" )
    assert_not found.called_exactly?( "stazione di Roma Termini" )
    assert_equal %w[ pleneuf val andre ], Nominatim.words( "Pléneuf-Val-André" )
  end

  test "a position is in a town, or in none" do
    name, found = nominatim( FIRENZE ).first.town( 43.7731, 11.2560 )
    assert_equal [ "Firenze, Italia", [ 43.7697955, 11.2556404 ] ], [ name, found.position ]
    assert_nil nominatim( { "error" => "Unable to geocode" } ).first.town( 40, 12 )
    assert_nil nominatim( FIRENZE.merge( "address" => { "region" => "France métropolitaine", "country" => "France" } ) ).first.town( 48.601, -2.548 )
  end

  test "a pin goes where the outline tells, or where the name is written when there is no outline to read" do
    square = { "geojson" => { "type" => "Polygon", "coordinates" => [ [ [ 11, 43 ], [ 12, 43 ], [ 12, 44 ], [ 11, 44 ], [ 11, 43 ] ] ] } }
    found = nominatim( FIRENZE ).first.town( 43.7731, 11.2560 ).last
    index, questions = nominatim( [ square ] )
    latitude, longitude = index.aim( found )
    assert_in_delta 43.5, latitude, 0.01
    assert_in_delta 11.5, longitude, 0.001
    assert_equal [ "/lookup", "R42602" ], questions.sole.then { |path, question| [ path, question[ :osm_ids ] ] }
    [ [], [ {} ], [ { "geojson" => { "type" => "GeometryCollection", "geometries" => [] } } ] ].each { |answer| assert_equal found.position, nominatim( answer ).first.aim( found ) }
  end

  test "it is asked no more than once a second" do
    index = Nominatim.new
    pauses = []
    index.define_singleton_method( :sleep ) { |seconds| pauses << seconds }
    3.times { index.send( :wait ) }
    assert_equal 2, pauses.length
    pauses.each { |pause| assert_in_delta Nominatim::PACE, pause, 0.05 }
  end
end

#	nominatim_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
