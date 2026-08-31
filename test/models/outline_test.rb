require "test_helper"

class OutlineTest < ActiveSupport::TestCase
  # the longitudes and latitudes of a shape around a point, given in meters to the east and to the north of it
  def ring( *corners, around: [ 2.35, 48.85 ] )
    longitude, latitude = around
    [ *corners, corners.first ].map { |east, north| [ longitude + east / ( 111_195.08 * Math.cos( latitude * Math::PI / 180 ) ), latitude + north / 111_195.08 ] }
  end

  def rectangle( west, south, east, north, **options )
    ring( [ west, south ], [ east, south ], [ east, north ], [ west, north ], **options )
  end

  def aim( type, coordinates )
    Outline.new( { "type" => type, "coordinates" => coordinates } ).aim
  end

  # how many meters from where it should be
  def assert_aimed( expected, aim, within = 1 )
    assert_operator Place.distance( expected, aim ), :<, within, "#{ aim } instead of #{ expected }"
  end

  test "the pin of an area is at its barycenter, whatever its size, and whichever way its corners turn" do
    assert_aimed [ 48.85, 2.35 ], aim( "Polygon", [ rectangle( -5000, -3000, 5000, 3000 ) ] ), 3
    assert_aimed [ 48.85, 2.35 ], aim( "Polygon", [ rectangle( -5000, -3000, 5000, 3000 ).reverse ] ), 3
    assert_aimed [ 48.85, 2.35 ], aim( "Polygon", [ rectangle( -4, -3, 4, 3 ) ] ), 0.001
    # two thirds of the way from a corner of a triangle to the opposite side
    assert_aimed ring( [ 1000, 1000 ] ).first.reverse, aim( "Polygon", [ ring( [ 0, 0 ], [ 3000, 0 ], [ 0, 3000 ] ) ] )
  end

  test "it is reckoned on the earth, not on a map" do
    # all that is within 20 degrees of a point, near the pole, and across the line where 180 degrees east is 180 degrees west
    [ [ 60, 10 ], [ 10, 179 ] ].each do |latitude, longitude|
      circle = Array.new( 361 ) do |i|
        turn, away, height = i * Math::PI / 180, 20 * Math::PI / 180, latitude * Math::PI / 180
        up = Math.asin( Math.sin( height ) * Math.cos( away ) + Math.cos( height ) * Math.sin( away ) * Math.cos( turn ) )
        across = Math.atan2( Math.sin( turn ) * Math.sin( away ) * Math.cos( height ), Math.cos( away ) - Math.sin( height ) * Math.sin( up ) )
        [ longitude + across * 180 / Math::PI, up * 180 / Math::PI ]
      end
      assert_aimed [ latitude, longitude ], aim( "Polygon", [ circle ] ), 100
    end
    # the northern half of the earth above 45 degrees, drawn as a rectangle: its barycenter is the pole
    assert_in_delta 90, aim( "Polygon", [ [ [ -180, 45 ], [ 180, 45 ], [ 180, 90 ], [ -180, 90 ], [ -180, 45 ] ] ] ).first, 0.01
  end

  test "when the barycenter is outside of the area, the pin is at the point of the area that is the closest to it" do
    # a horseshoe open to the east: 3 km by 3 km, 1 km thick, whose barycenter is 1.36 km from its back, in the open
    horseshoe = ring( [ 0, 0 ], [ 3000, 0 ], [ 3000, 1000 ], [ 1000, 1000 ], [ 1000, 2000 ], [ 3000, 2000 ], [ 3000, 3000 ], [ 0, 3000 ] )
    assert_aimed ring( [ 1000, 1500 ] ).first.reverse, aim( "Polygon", [ horseshoe ] )
    # around a hole that is off its middle
    assert_aimed ring( [ -500, 0 ] ).first.reverse, aim( "Polygon", [ rectangle( -3000, -3000, 3000, 3000 ), rectangle( -500, -1000, 1500, 1000 ) ] ), 60
  end

  test "France is metropolitan France: what is within the waters of the widest part counts, and what is beyond them doesn't" do
    mainland = [ rectangle( -400_000, -400_000, 400_000, 400_000, around: [ 2.5, 46.5 ] ) ]
    corsica = [ rectangle( 560_000, -500_000, 640_000, -320_000, around: [ 2.5, 46.5 ] ) ]
    guyane = [ rectangle( -200_000, -200_000, 200_000, 200_000, around: [ -53, 4 ] ) ]
    alone = aim( "MultiPolygon", [ mainland ] )
    assert_aimed [ 46.5, 2.5 ], alone, 6_000
    assert_aimed alone, aim( "MultiPolygon", [ guyane, mainland ] )

    with_corsica = aim( "MultiPolygon", [ guyane, corsica, mainland ] )
    # counted by hand too, on a picture of the two with a dot for every hundredth of a degree, each weighing what it is on the earth
    assert_in_delta 17_500, Place.distance( alone, with_corsica ), 300
    assert_operator with_corsica.last, :>, alone.last
  end

  test "a street has its pin on it, at the point the closest to its middle, and a point has it there" do
    assert_aimed [ 48.85, 2.35 ], aim( "LineString", ring( [ -300, 0 ], [ 300, 0 ] ).first( 2 ) )
    # one that turns at a right angle: its middle is off it, 800 thirds of a meter along the longer side
    assert_aimed ring( [ 800 / 3.0, 0 ] ).first.reverse, aim( "LineString", ring( [ 0, 0 ], [ 400, 0 ], [ 400, 200 ] ).first( 3 ) )
    assert_aimed [ 48.85, 2.35 ], aim( "MultiLineString", [ ring( [ -300, 0 ], [ 0, 0 ] ).first( 2 ), ring( [ 0, 0 ], [ 300, 0 ] ).first( 2 ) ] )
    assert_equal [ 40.0, 12.0 ], aim( "Point", [ 12.0, 40.0 ] ).map { |angle| angle.round( 9 ) }
  end
end

#	outline_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
