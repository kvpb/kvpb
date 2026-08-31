require "test_helper"

class GazetteersControllerTest < ActionDispatch::IntegrationTest
  ZION = [ "Zion", 37.2982, -113.0263 ].freeze
  MOAB = [ "Moab", 38.5733, -109.5498 ].freeze

  def send_files( files, details: nil )
    details ||= files.values.map { |bytes| { sha256: Digest::SHA256.hexdigest( bytes ), written_at: Time.utc( 2026, 1, 2, 3, 4, 5 ).to_i * 1000 } }
    uploads = files.map { |name, bytes| Rack::Test::UploadedFile.new( StringIO.new( bytes ), "application/octet-stream", original_filename: name ) }
    post backend_map_path, params: { files: uploads, details: details.to_json }
  end

  test "the map's files are an admin's alone" do
    gazetteer = Gazetteer.receive( "utah.kml", kml( ZION ) )

    [ nil, :two ].each do |name|
      sign_in_as( users( name ) ) if name
      [ backend_map_path, gazetteer_path( gazetteer ) ].each do |address|
        get address
        assert_redirected_to root_path
      end
      assert_no_difference( [ "Gazetteer.count", "MapFolder.names.length" ] ) do
        send_files( { "others.kml" => kml( MOAB ) } )
        delete gazetteer_path( gazetteer )
        patch publish_gazetteer_path( gazetteer )
      end
      assert gazetteer.reload.waiting?
    end
  end

  test "files come in whole, and their places wait to be published" do
    sign_in_as( users( :one ) )
    utah, others = kml( ZION, MOAB ), geojson( [ { name: "Reykjavík" }, { type: "Point", coordinates: [ -21.9426, 64.1466 ] } ] )

    assert_difference( "Gazetteer.waiting.count", 2 ) { send_files( { "utah.kml" => utah, "others.geojson" => others } ) }

    assert_equal utah.b, MapFolder.read( "utah.kml" ).b
    assert_empty Place.published
    follow_redirect!
    assert_select ".file_name", text: "utah.kml"
    assert_select "td", text: "/map?position=reykjavik"
    assert_select "form[action$='/publish'] button", text: "Publish", count: 2
  end

  test "a file damaged on the way, or that the map doesn't read, is refused, in words, and the others come in" do
    sign_in_as( users( :one ) )
    utah, others = kml( ZION ), kml( MOAB )
    details = [ utah, others, "not a map", "a" ].map { |bytes| { sha256: Digest::SHA256.hexdigest( bytes ) } }

    send_files( { "utah.kml" => utah.chop, "others.kml" => others, "broken.kml" => "not a map", "map.pdf" => "a" }, details: details )

    assert_equal [ "others.kml" ], MapFolder.names
    assert_match "utah.kml was damaged on the way.", flash[ :alert ]
    assert_match "broken.kml: ", flash[ :alert ]
    assert_match "The map doesn’t read .pdf.", flash[ :alert ]
  end

  test "publishing puts its places on the map, in place of those of the former version" do
    sign_in_as( users( :one ) )
    first = Gazetteer.receive( "places.kml", kml( ZION ) )
    patch publish_gazetteer_path( first )
    second = Gazetteer.receive( "places.kml", kml( ZION, MOAB ) )

    patch publish_gazetteer_path( second )

    assert_equal "Published.", flash[ :notice ]
    assert_equal [ second.id ], Gazetteer.published.ids
    assert_equal %w[ moab zion ], Place.published.map( &:identifier ).sort
  end

  test "a file comes back as it came in" do
    sign_in_as( users( :one ) )
    bytes = kml( ZION )

    get gazetteer_path( Gazetteer.receive( "utah.kml", bytes ) )

    assert_equal bytes.b, response.body.b
    assert_match "attachment; filename=\"utah.kml\"", response.headers[ "Content-Disposition" ]
    assert_equal "sha-256=:#{ Digest::SHA256.base64digest( bytes ) }:", response.headers[ "Repr-Digest" ]
  end

  test "deleting a file takes it off the server, and its places off the map" do
    sign_in_as( users( :one ) )
    gazetteer = publish_places( ZION )

    delete gazetteer_path( gazetteer )

    assert_empty MapFolder.names
    assert_empty Place.all
    follow_redirect!
    assert_select ".log td", text: "deleted"
  end

  test "what the map doesn't show of a file is told" do
    sign_in_as( users( :one ) )
    point = [ { name: "Zion" }, { type: "Point", coordinates: [ -113.0263, 37.2982 ] } ]
    line = [ { name: "A road" }, { type: "LineString", coordinates: [ [ 0, 0 ], [ 1, 1 ] ] } ]
    send_files( { "utah.geojson" => geojson( point, line, line, [ { name: "Nowhere" }, nil ] ) } )

    get backend_map_path

    assert_select "dt", text: "left out"
    assert_select "dd", text: "2 lines, 1 place without a position"
  end
end

#	gazetteers_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
