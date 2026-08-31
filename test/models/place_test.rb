require "test_helper"

class PlaceTest < ActiveSupport::TestCase
  teardown { Current.language = nil }

  test "the latest place comes first, those without a date last, as their file gives them" do
    publish_places( [ "None", 1, 1 ], [ "Old", 1, 1, stamp( "2018" ) ], [ "Neither", 1, 1 ], [ "New", 1, 1, stamp( "2020-02-01" ) ], [ "Between", 1, 1, stamp( "2019-05" ) ] )
    assert_equal %w[ New Between Old None Neither ], Place.published.latest_first.map( &:name )
  end

  test "an address is made of the name, in its own letters when they aren't Latin ones" do
    { "Zion National Park" => "zion-national-park", "Mont-Saint-Michel" => "mont-saint-michel", "Žižkov / Praha" => "zizkov-praha", "東京" => "東京", "Санкт-Петербург" => "санкт-петербург", "ベルリン・ミッテ" => "ベルリン-ミッテ", "…" => "place" }.each do |name, identifier|
      assert_equal identifier, Place.identifier_for( name, Set.new ), name
    end
  end

  test "what is next to a pin is the first of the words for it, but in a file, whose names are its own" do
    assert_equal( { "gallery" => "Paris", "hand" => "Paris", "file" => "Paris, France" }, Place::ORIGINS.reverse.index_with { |origin| Place.new( origin: origin, name: "Paris, France" ).label }.slice( "gallery", "hand", "file" ) )
    assert_equal [ "Zion", "," ], [ ", Zion", "," ].map { |name| Place.new( origin: "hand", name: name ).label }
  end

  test "a description of nothing but spaces is none" do
    assert_equal [ nil, "red" ], [ " \r\n", " red\n" ].map { |words| Place.new( description: words ).description }
  end

  test "what is told of a place reads without the HTML it is in" do
    assert_equal "A red canyon", Place.new( description: "<p>A <strong>red</strong> canyon</p>" ).text
    assert_equal "", Place.new.text
  end

  test "coordinates read as ISO 6709 has them, without sixty seconds" do
    assert_equal "0°0′0″N 0°0′0″E", Place.coordinates( 0, 0 )
    assert_equal "25°20′40″S 131°2′13″E", Place.coordinates( -25.3444, 131.0369 )
    assert_equal "38°0′0″N 1°0′0″W", Place.coordinates( 37.99999, -0.99999 )
  end

  test "days as Karl writes them, in the order of each language" do
    { [ "2019", "2019" ] => %w[ 2019 2019 2019 2019 ],
      [ "2019", "2021" ] => %w[ 2019-2021 2019-2021 2019-2021 2019-2021 ],
      [ "2019-07", "2019-07" ] => %w[ 07.2019 07.2019 07.2019 2019.07 ],
      [ "2019-07", "2019-08" ] => %w[ 07.2019-08.2019 07.2019-08.2019 07.2019-08.2019 2019.07-2019.08 ],
      [ "2019-07-01", "2019-07-01" ] => %w[ 07.01.2019 01.07.2019 01.07.2019 2019.07.01 ],
      [ "2019-07-14", "2019-07-20" ] => %w[ 07.14.2019-07.20.2019 14.07.2019-20.07.2019 14.07.2019-20.07.2019 2019.07.14-2019.07.20 ]
    }.each do |( first, last ), words|
      place = Place.new( starts_on: WrittenDate.read_days( first ).first, ends_on: WrittenDate.read_days( last ).last )
      %w[ en fr de ja ].zip( words ).each do |language, expected|
        Current.language = language
        assert_equal expected, place.dates_label
      end
    end
    assert_nil Place.new.dates_label
  end

  private
    def stamp( date ) = "<TimeStamp><when>#{ date }</when></TimeStamp>"
end

#	place_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
