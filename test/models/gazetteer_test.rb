require "test_helper"

class GazetteerTest < ActiveSupport::TestCase
  ZION = [ "Zion", 37.2982, -113.0263 ].freeze
  MOAB = [ "Moab", 38.5733, -109.5498 ].freeze

  test "a file is kept as it came, and its places wait until it is published" do
    bytes = kml( ZION, MOAB )
    gazetteer = Gazetteer.receive( "utah.kml", bytes )
    assert_equal bytes.b, MapFolder.read( "utah.kml" ).b
    assert gazetteer.waiting?
    assert_equal %w[ zion moab ], gazetteer.places.map( &:identifier )
    assert_empty Place.published
    gazetteer.publish
    assert_equal %w[ moab zion ], Place.published.map( &:identifier ).sort
  end

  test "the same file sent again is that file" do
    gazetteer = Gazetteer.receive( "utah.kml", kml( ZION ) )
    assert_equal gazetteer, Gazetteer.receive( "utah.kml", kml( ZION ) )
    assert_equal 1, Gazetteer.count
  end

  test "a new version takes the place of the former one when it is published, at the same addresses, and the former one may come back" do
    first = publish_places( ZION, MOAB )
    second = Gazetteer.receive( "places.kml", kml( ZION, [ "Bryce", 37.593, -112.1871 ] ) )
    assert_equal %w[ moab zion ], Place.published.map( &:identifier ).sort
    second.publish
    assert_equal %w[ bryce zion ], Place.published.map( &:identifier ).sort
    assert_equal second, Place.published.find_by!( identifier: "zion" ).gazetteer
    first.reload.publish
    assert_equal %w[ moab zion ], Place.published.map( &:identifier ).sort
    assert_not second.reload.published?
  end

  test "two places of one name have an address each, in one file or in two" do
    publish_places( ZION, ZION )
    other = Gazetteer.receive( "others.kml", kml( ZION, [ "東京", 35.68, 139.76 ] ) )
    assert_equal %w[ zion zion-2 ], Place.published.map( &:identifier ).sort
    assert_equal %w[ zion-3 東京 ], other.places.map( &:identifier )
  end

  test "a file that is deleted takes its places with it, and leaves a line in the log" do
    publish_places( ZION ).destroy!
    assert_empty Place.all
    assert_empty MapFolder.names
    assert_equal %w[ deleted received ], MapFolder.lines.map( &:second )
  end

  test "a file that can't be read isn't kept" do
    [ [ "utah.kml", "Utah" ], [ "utah.doc", kml( ZION ) ], [ "utah", kml( ZION ) ] ].each do |name, bytes|
      assert_raises( PlaceFile::Unreadable ) { Gazetteer.receive( name, bytes ) }
    end
    assert_empty MapFolder.names
  end
end

#	gazetteer_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
