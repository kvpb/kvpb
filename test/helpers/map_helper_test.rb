require "test_helper"

class MapHelperTest < ActionView::TestCase
  include ApplicationHelper

  # choices are read from Setting, where a page's address may not have a say without an admin
  def admin? = false

  test "a place is where Mercator's projection puts it" do
    {
      [ 0, 0 ] => [ 0.5, 0.5 ], [ 85.0511288, 180 ] => [ 1, 0 ], [ -85.0511288, -180 ] => [ 0, 1 ], [ 66.5132604, -90 ] => [ 0.25, 0.25 ], [ -66.5132604, 90 ] => [ 0.75, 0.75 ],
      # the poles are infinitely far: they are put on the edges
      [ 90, 0 ] => [ 0.5, 0 ], [ -90, 0 ] => [ 0.5, 1 ]
    }.each do |( latitude, longitude ), position|
      map_position( Place.new( latitude: latitude, longitude: longitude ) ).zip( position ).each { |number, expected| assert_in_delta expected, number, 0.0000001, [ latitude, longitude ].to_s }
    end
  end

  test "every kind there is has a word in every language" do
    PlaceFile::KINDS.each_key { |kind| assert_empty %i[ de ja ] - ManualTranslation::WORDS.fetch( kind ).keys }
  end

  test "every ground there is to choose has its layers, its closest scale and its credit" do
    assert_equal Setting::CHOICES.fetch( :map_ground ).sort, MapHelper::GROUNDS.keys.sort
    MapHelper::GROUNDS.each do |name, ground|
      ground[ :layers ].each { |layer| assert_equal %w[ {x} {y} {z} ], layer[ :address ].scan( /\{.\}/ ).sort, name }
      assert_operator ground[ :near ], :<=, ground[ :last ], name
    end
  end

  test "colors are changed for colorblind visitors, and greys are not" do
    MapHelper::SIGHTS.each { |ground, matrix| matrix.each { |row| assert_in_delta 1, row.sum, 0.0021, ground } }
  end

  test "a place's title tells how wide its widest word is, as it is read, and its coordinates come after its name" do
    coordinates = %(<p class="coordinates">0°0′0″N 0°0′0″E</p>)
    assert_dom_equal %(<div class="place_name"><h1 style="--word: #{ Arial.widest_word( "l’Archevêché," ) }">pont de l’Archevêché, Paris</h1> #{ coordinates }</div>), map_title( Place.new( name: "pont de l'Archevêché, Paris", latitude: 0, longitude: 0 ) )
    assert_dom_equal %(<div class="place_name"><h1 style="--word: #{ Arial.widest_word( "&" ) }">&amp;</h1> #{ coordinates }</div>), map_title( Place.new( name: "&", latitude: 0, longitude: 0 ) )
  end

  test "Karl's words for a place are set as an album's are, and a file's are HTML already" do
    assert_equal "<p>“Red”\n<br />rock</p>\n\n<p>and sky</p>", map_description( Place.new( origin: "hand", description: "\"Red\"\r\nrock\r\n\r\nand sky<script>alert( 1 )</script>" ) ).sub( "alert( 1 )", "" )
    assert_equal "<p>Red</p>", map_description( Place.new( origin: "file", description: "<p>Red</p>" ) )
  end

  test "a period may only be put on two lines between its dates, and a day stays whole" do
    assert_equal "08.27.2026", map_dates( Place.new( starts_on: "2026-08-27", ends_on: "2026-08-27" ) )
    assert_dom_equal "05.21.2024-<wbr>05.28.2024", map_dates( Place.new( starts_on: "2024-05-21", ends_on: "2024-05-28" ) )
  end

  test "what a file holds that isn't shown is counted in words" do
    assert_equal "1 line, 2 shapes, 3 places without a position", left_out( Gazetteer.new( left_out: { "lines" => 1, "shapes" => 2, "nowhere" => 3 } ) )
  end
end

#	map_helper_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
