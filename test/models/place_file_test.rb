require "test_helper"

class PlaceFileTest < ActiveSupport::TestCase
  test "a map of Google's: the places, their folders for kinds, their days, and what is left out" do
    lines = "<Placemark><name>Road</name><LineString><coordinates>1,2 3,4</coordinates></LineString></Placemark>"
    file = PlaceFile.new( "map.kml", kml(
      [ "Zion", 37.2982, -113.0263, "<TimeSpan><begin>2019-07-14</begin><end>2019-07-16</end></TimeSpan><description><![CDATA[A <b>canyon</b>.<br><img src=\"https://mymaps.usercontent.google.com/1\"/>]]></description>" ],
      [ "Uluru", -25.3444, 131.0369, "<TimeStamp><when>2020-08</when></TimeStamp>" ], folder: "Mes voyages"
    ).sub( "</Document>", "#{ lines }</Document>" ) )
    zion, uluru = file.points
    assert_equal [ "Zion", "travel", 37.2982, -113.0263, Date.new( 2019, 7, 14 )..Date.new( 2019, 7, 16 ) ], zion.to_a.first( 5 )
    assert_equal "<p>A <b>canyon</b>.<br></p>", zion.description
    assert_equal [ "Uluru", "travel", -25.3444, 131.0369, Date.new( 2020, 8, 1 )..Date.new( 2020, 8, 31 ), nil ], uluru.to_a
    assert_equal( { "lines" => 1 }, file.left_out )
  end

  test "the columns of a map of Google's tell more than the placemark does" do
    columns = "<description>all of it</description><ExtendedData><Data name=\"Date\"><value>du 14 au 16 juillet 2019</value></Data><Data name=\"Type\"><value>Découverte</value></Data><Data name=\"Description\"><value>Its own.</value></Data></ExtendedData>"
    zion = PlaceFile.new( "visits.kml", kml( [ "Zion", 37.2982, -113.0263, columns ] ) ).points.first
    assert_equal [ "discovery", Date.new( 2019, 7, 14 )..Date.new( 2019, 7, 16 ), "<p>Its own.</p>" ], [ zion.kind, zion.days, zion.description ]
  end

  test "a file's name tells the kind of its places when nothing nearer does, and a place's name its date" do
    zion, moab = PlaceFile.new( "Visites 2019.kml", kml( [ "2019-07-14 Zion", 37.2982, -113.0263 ], [ "Moab", 38.5733, -109.5498 ] ) ).points
    assert_equal [ "Zion", "visit", Date.new( 2019, 7, 14 )..Date.new( 2019, 7, 14 ) ], [ zion.name, zion.kind, zion.days ]
    assert_equal [ "Moab", "visit", nil ], [ moab.name, moab.kind, moab.days ]
  end

  test "a place's name takes the capitals of its own language" do
    names = PlaceFile.new( "map.kml", kml( [ "Musée du Louvre", 48.8606, 2.3376 ], [ "2020-08-02 Tour Eiffel", 48.8584, 2.2945 ], [ "Mont-Saint-Michel", 48.636, -1.5115 ], [ "Torre Eiffel", 48.8584, 2.2945 ] ) ).points.map( &:name )
    assert_equal [ "musée du Louvre", "tour Eiffel", "Mont-Saint-Michel", "Torre Eiffel" ], names
  end

  test "a zipped map is the first one in the zip file" do
    assert_equal [ "Zion" ], PlaceFile.new( "map.kmz", kmz( kml( [ "Zion", 37.2982, -113.0263 ] ) ) ).points.map( &:name )
  end

  test "the points of a receiver, dated from the day it was there" do
    points = "<wpt lat=\"37.2982\" lon=\"-113.0263\"><time>2019-07-15T02:30:00Z</time><name>Zion</name><desc>Hot.</desc><link href=\"https://www.nps.gov/zion/\"><text>Its park</text></link><type>Exploration</type></wpt>"
    file = PlaceFile.new( "2019.gpx", gpx( points + "<trk><trkseg><trkpt lat=\"1\" lon=\"2\"/></trkseg></trk>" ) )
    assert_equal [ [ "Zion", "exploration", 37.2982, -113.0263, Date.new( 2019, 7, 14 )..Date.new( 2019, 7, 14 ), "<p>Hot.</p>\n<p><a href=\"https://www.nps.gov/zion/\">Its park</a></p>" ] ], file.points.map( &:to_a )
    assert_equal( { "lines" => 1 }, file.left_out )
  end

  test "the features of GeoJSON, whatever they are made of" do
    file = PlaceFile.new( "map.geojson", geojson(
      [ { title: "Zion", from: "2019-07", to: "2019-08", category: "visit" }, { type: "Point", coordinates: [ -113.0263, 37.2982, 1200 ] } ],
      [ { name: "Fiji" }, { type: "Point", coordinates: [ 190, -17.7 ] } ],
      [ { name: "Two" }, { type: "GeometryCollection", geometries: [ { type: "MultiPoint", coordinates: [ [ 1, 2 ], [ 3, 4 ] ] }, { type: "Polygon", coordinates: [] } ] } ],
      [ { name: "Nowhere" }, nil ]
    ) )
    assert_equal [ [ "Zion", 37.2982, -113.0263 ], [ "Fiji", -17.7, -170.0 ], [ "Two", 2.0, 1.0 ], [ "Two", 4.0, 3.0 ] ], file.points.map { |point| point.to_a.values_at( 0, 2, 3 ) }
    assert_equal Date.new( 2019, 7, 1 )..Date.new( 2019, 8, 31 ), file.points.first.days
    assert_equal( { "shapes" => 1, "nowhere" => 1 }, file.left_out )
  end

  test "the places Google gives back aren't dated from the day they were saved, nor at 0, 0" do
    zion = { google_maps_url: "http://maps.google.com/?cid=1", date: "2021-05-03T12:00:00Z", location: { name: "Zion National Park", address: "Utah" } }
    lost = { google_maps_url: "http://maps.google.com/?cid=2", date: "2021-05-03T12:00:00Z" }
    file = PlaceFile.new( "Saved Places.json", geojson( [ zion, { type: "Point", coordinates: [ -113.0263, 37.2982 ] } ], [ lost, { type: "Point", coordinates: [ 0, 0 ] } ] ) )
    assert_equal [ [ "Zion National Park", nil ] ], file.points.map { |point| [ point.name, point.days ] }
    assert_equal( { "nowhere" => 1 }, file.left_out )
  end

  test "a place without a name goes by its position" do
    assert_equal "37°17′54″N 113°1′35″W", PlaceFile.new( "map.kml", kml( [ "", 37.2982, -113.0263 ] ) ).points.first.name
  end

  test "what isn't a map is refused, whatever its name says" do
    { "a.kml" => "<html></html>", "b.kml" => "", "c.kml" => kml( [ "Zion", 37.2982, -113.0263 ] ).first( 200 ), "d.kmz" => "PK", "e.kmz" => Zip::OutputStream.write_buffer { |zip| zip.put_next_entry( "a.txt" ) }.string,
      "f.gpx" => kml( [ "Zion", 37.2982, -113.0263 ] ), "g.geojson" => "{", "h.json" => "[ 1 ]", "i.json" => "{}", "j.kml" => kml, "k.json" => "\xFF".b }.each do |name, bytes|
      assert_raises( PlaceFile::Unreadable, name ) { PlaceFile.new( name, bytes ) }
    end
  end

  test "no script gets in with a description" do
    zion = PlaceFile.new( "map.kml", kml( [ "Zion", 37.2982, -113.0263, "<description><![CDATA[<script>alert( 1 )</script><a href=\"javascript:alert( 1 )\" onclick=\"alert( 1 )\">Zion</a>]]></description>" ] ) ).points.first
    assert_no_match( /javascript|onclick|<script/, zion.description )
  end
end

#	place_file_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
