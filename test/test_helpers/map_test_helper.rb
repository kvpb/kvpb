# files of the map, as the programs that make them write them
module MapTestHelper
  # places: [ name, latitude, longitude, what else the placemark holds ]
  def kml( *places, folder: nil )
    placemarks = places.map { |name, latitude, longitude, rest| "<Placemark><name>#{ name }</name>#{ rest }<Point><coordinates>#{ longitude },#{ latitude },0</coordinates></Point></Placemark>" }.join
    placemarks = "<Folder><name>#{ folder }</name>#{ placemarks }</Folder>" if folder
    "<?xml version=\"1.0\" encoding=\"UTF-8\"?><kml xmlns=\"http://www.opengis.net/kml/2.2\"><Document><name>Map</name>#{ placemarks }</Document></kml>"
  end

  def kmz( kml )
    Zip::OutputStream.write_buffer do |zip|
      zip.put_next_entry( "images/icon-1.png" )
      zip.write( "not a map" )
      zip.put_next_entry( "doc.kml" )
      zip.write( kml )
    end.string
  end

  def gpx( points )
    "<?xml version=\"1.0\"?><gpx version=\"1.1\" xmlns=\"http://www.topografix.com/GPX/1/1\">#{ points }</gpx>"
  end

  def geojson( *features )
    features = features.map { |properties, geometry| { type: "Feature", properties: properties, geometry: geometry } }
    { type: "FeatureCollection", features: features }.to_json
  end

  # puts places out on the map, and gives their file back
  def publish_places( *places, name: "places.kml", folder: nil )
    Gazetteer.receive( name, kml( *places, folder: folder ) ).tap( &:publish )
  end
end

#	map_test_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
