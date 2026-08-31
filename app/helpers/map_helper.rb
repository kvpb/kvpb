module MapHelper
  GIBS = "https://gibs.earthdata.nasa.gov/wmts/epsg3857/best"
  OSM_LINK = "https://www.openstreetmap.org/copyright"
  GIBS_LINK = "https://www.earthdata.nasa.gov/engage/open-data-services-software/earthdata-developer-portal/gibs-api"

  # What the places stand on, by Setting's names: layers laid on one another, each made of the square pictures a server gives of the world for every scale, 1 of them at the scale 0, 4 at the scale 1, 16 at the scale 2…
  # layers: the class the stylesheet draws them by; whether they are pictures, or masks for a color of the page to show through; their address; the scales there are pictures for. sharp: whether a dense screen is given those of the next scale, which are finer but have their words smaller
  # near: the scale a place is looked at from; last: the closest there is
  GROUNDS = {
    "drawing" => {
      layers: [
        { name: "land", mask: true, address: "#{ GIBS }/OSM_Land_Mask/default/GoogleMapsCompatible_Level9/{z}/{y}/{x}.png", last: 9 },
        { name: "lines", mask: true, address: "#{ GIBS }/Reference_Features/default/GoogleMapsCompatible_Level9/{z}/{y}/{x}.png", last: 9 }
      ],
      names: { name: "names", mask: true, address: "#{ GIBS }/Reference_Labels/default/GoogleMapsCompatible_Level9/{z}/{y}/{x}.png", last: 9 },
      sharp: true, near: 6, last: 10
    },
    "streets" => {
      layers: [ { name: "streets", address: "https://tile.openstreetmap.org/{z}/{x}/{y}.png", last: 19 } ],
      sharp: false, near: 14, last: 19
    },
    "satellite" => {
      layers: [
        { name: "earth", address: "#{ GIBS }/BlueMarble_ShadedRelief_Bathymetry/default/GoogleMapsCompatible_Level8/{z}/{y}/{x}.jpeg", last: 8 },
        { name: "earth", address: "#{ GIBS }/Landsat_WELD_CorrectedReflectance_TrueColor_Global_Annual/default/2000-12-01/GoogleMapsCompatible_Level12/{z}/{y}/{x}.jpeg", first: 9, last: 12 }
      ],
      names: { name: "names", mask: true, address: "#{ GIBS }/Reference_Labels/default/GoogleMapsCompatible_Level9/{z}/{y}/{x}.png", last: 9 },
      sharp: true, near: 10, last: 13
    }
  }.freeze

  def map_ground( name = choice( :map_ground ) )
    ground = GROUNDS.fetch( name )
    layers = ground[ :layers ]
    layers += [ ground[ :names ] ] if ground[ :names ] && choice( :map_names ) == "shown"
    { **ground.except( :names ), layers: layers }
  end

  # What the colors of a ground become for colorblind visitors: a matrix from red, green and blue to the same, which leaves greys as they are. Each was worked out from the colors the pictures are made of, as those of the code were (color_blindness.js): the least movement that keeps every two of them apart (CIEDE2000) without one of the three receptors (Brettel, Viénot and Mollon 1997), by day and by night
  SIGHTS = {
    "streets" => [ [ 1.231, -0.707, 0.477 ], [ -0.059, 0.665, 0.395 ], [ -0.556, -0.002, 1.558 ] ],
    "satellite" => [ [ 0.97, 0.452, -0.422 ], [ -0.394, 1.782, -0.387 ], [ -1.279, 1.835, 0.444 ] ]
  }.freeze

  def map_sight( ground = choice( :map_ground ) )
    matrix = SIGHTS[ ground ]
    return if second_switch.nil? || matrix.nil?
    values = matrix.map { |row| [ *row, 0, 0 ].join( " " ) }.push( "0 0 0 1 0" ).join( " " )
    tag.svg( tag.filter( tag.feColorMatrix( type: "matrix", values: values ), id: "map_sight", "color-interpolation-filters": "sRGB" ), width: 0, height: 0, "aria-hidden": true )
  end

  # who made the ground, as each asks to be told
  def map_credit( ground = choice( :map_ground ) )
    street_map = link_to( manually_translate( "© OpenStreetMap contributors" ), OSM_LINK, lang: language_of( "© OpenStreetMap contributors" ) )
    return street_map if ground == "streets"
    nasa = link_to( "NASA EOSDIS GIBS", GIBS_LINK )
    ground == "drawing" ? safe_join( [ nasa, street_map ], ", " ) : nasa
  end

  # where a place is on the map: from 0 to 1 across the world and down it, by Mercator's projection, which every one of these pictures is in
  def map_position( place )
    sine = Math.sin( place.latitude.clamp( -85.05113, 85.05113 ) * Math::PI / 180 )
    [ ( place.longitude + 180 ) / 360, 0.5 - Math.log( ( 1 + sine ) / ( 1 - sine ) ) / ( 4 * Math::PI ) ].map { |number| number.round( 9 ) }
  end

  def map_kind( place )
    tag.span( manually_translate( place.kind ), lang: language_of( place.kind ), class: "place_kind" ) if place.kind
  end

  # the name of a place that is open, with how many ems wide the widest of its words is, for none to be cut in two where there is little room (map.css), then its coordinates (Karl, 2026-12-26: "Print the string of coordinates after that of the location.")
  def map_title( place )
    name = smart_quotes( place.name )
    # tag.h1( name, style: "--word: #{ Arial.widest_word( CGI.unescapeHTML( name ) ) }" )
    title = tag.h1( name, style: "--word: #{ Arial.widest_word( CGI.unescapeHTML( name ) ) }" )
    tag.div( safe_join( [ title, tag.p( place.coordinates, class: "coordinates" ) ], " " ), class: "place_name" )
  end

  # what is told of a place: a file's words are HTML, cleaned when it was read (PlaceFile), and Karl's own are written as an album's are
  def map_description( place )
    place.origin == "file" ? place.description.html_safe : smart_format( place.description )
  end

  # whether a place shows its photographs: those of a place that a file or a hand tells of wait, as the gallery's own places do, for Karl to show them
  def map_photos?
    choice( :map_gallery ) == "shown" || admin?
  end

  # what a photograph is called for those who can't see it
  def map_photo_name( photo, place )
    photo.title.presence || photo.album.title.presence || place.label
  end

  # its dates, a period being on two lines, a date on each, where there isn't room for both on one
  def map_dates( place )
    safe_join( place.dates_label.split( "-" ), safe_join( [ "-", tag.wbr ] ) )
  end

  # what a file holds that the map doesn't show
  LEFT_OUT = { "lines" => %w[ line lines ], "shapes" => %w[ shape shapes ], "nowhere" => [ "place without a position", "places without a position" ] }.freeze

  def left_out( gazetteer )
    gazetteer.left_out.map { |name, count| pluralize( count, *LEFT_OUT.fetch( name ) ) }.join( ", " )
  end

  # the world as it is without JavaScript: the pictures of one scale, those of the scale 2 being 16
  def map_still( ground = choice( :map_ground ), scale = 2 )
    side = 2**scale
    pieces = map_ground( ground )[ :layers ].reject { |layer| layer[ :first ] }.map do |layer|
      pictures = Array.new( side * side ) do |i|
        y, x = i.divmod( side )
        address = layer[ :address ].sub( "{z}", scale.to_s ).sub( "{y}", y.to_s ).sub( "{x}", x.to_s )
        layer[ :mask ] ? tag.div( class: "picture", style: "mask-image: url( '#{ address }' )" ) : image_tag( address, alt: "", class: "picture" )
      end
      tag.div( safe_join( pictures ), class: "layer #{ layer[ :name ] }" )
    end
    safe_join( pieces )
  end
end

#	map_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
