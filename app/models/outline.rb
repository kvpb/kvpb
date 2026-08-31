# The outline of a place on the earth, as GeoJSON writes it, and where the pin that stands for the whole of it goes: "the point within the area closest to the barycenter of the main area, so 'France' means the barycenter of metropolitan France, and so on"
# (Karl, 2026-12-25). It is worked out on the plane of Lambert's azimuthal projection, which keeps the areas, around the barycenter itself
class Outline
  SHAPES = %w[ Polygon MultiPolygon LineString MultiLineString Point MultiPoint ].freeze
  WATERS = 370_400 # meters, or 200 nautical miles, how far the sea is a country's: a part within the waters of the widest one is of the main area with it, as Corsica is of metropolitan France, and one beyond them isn't, as Guyane
  STEP = 0.5 # degrees: a border along a parallel is a straight line in the file and a curve on the earth, which it is cut into pieces for

  def initialize( geometry )
    @shape = geometry[ "type" ].delete_prefix( "Multi" )
    parts = geometry[ "type" ].start_with?( "Multi" ) ? geometry[ "coordinates" ] : [ geometry[ "coordinates" ] ]
    # whatever it is, its parts are made of rings, and those of corners: a longitude and a latitude
    @parts = { "Polygon" => parts, "LineString" => parts.map { |line| [ line ] }, "Point" => parts.map { |point| [ [ point ] ] } }.fetch( @shape )
    @parts = @parts.map { |rings| rings.map { |ring| cut( ring ) } }
  end

  # the latitude and the longitude
  def aim
    area = main_area
    center = barycenter( area )
    return center.reverse if @shape == "Point"
    rings = on_plane( area, center )
    return center.reverse if @shape == "Polygon" && rings.any? { |part| around?( part ) }
    from_plane( *closest( rings.flatten( 1 ), 0, 0 ), center ).reverse
  end

  private
    def cut( ring )
      return ring if ring.one?
      ring.each_cons( 2 ).flat_map do |( longitude, latitude ), ( longitude_next, latitude_next )|
        pieces = [ ( [ ( longitude_next - longitude ).abs, ( latitude_next - latitude ).abs ].max / STEP ).ceil, 1 ].max
        Array.new( pieces ) { |i| [ longitude + ( longitude_next - longitude ) * i / pieces.to_f, latitude + ( latitude_next - latitude ) * i / pieces.to_f ] }
      end << ring.last
    end

    def main_area
      return @parts if @parts.one?
      widest = @parts.max_by { |rings| weigh( on_plane( [ rings ], rings.first.first ).first ).first }
      center = barycenter( [ widest ] )
      shore = on_plane( [ widest ], center ).first
      @parts.zip( on_plane( @parts, center ) ).filter_map do |rings, part|
        corner = part.first.min_by { |x, y| Math.hypot( x, y ) }
        rings if rings.equal?( widest ) || shore.any? { |ring| sides( ring ).any? { |side| away( closest_on( side, *corner ), corner ) < WATERS } }
      end
    end

    # the plane is laid on what is thought to be the barycenter, and laid again on the one that is found there
    def barycenter( parts )
      corners = parts.flat_map( &:first )
      center = [ 0, 1, 2 ].map { |axis| corners.sum { |corner| on_sphere( *corner )[ axis ] } }.then { |x, y, z| [ degrees( Math.atan2( y, x ) ), degrees( Math.atan2( z, Math.hypot( x, y ) ) ) ] }
      return center if @shape == "Point"
      4.times do
        weights = on_plane( parts, center ).map { |rings| weigh( rings ) }
        total = weights.sum( &:first )
        return center if total.zero?
        center = from_plane( weights.sum { |weight, x, _| weight * x } / total, weights.sum { |weight, _, y| weight * y } / total, center )
      end
      center
    end

    # how much a part weighs, by its area without its holes, or its length, and the middle of that weight
    def weigh( rings )
      weights = rings.each_with_index.map do |ring, i|
        weight, x, y = @shape == "Polygon" ? weigh_area( ring ) : weigh_line( ring )
        [ i.zero? ? weight : -weight, x, y ]
      end
      total = weights.sum( &:first )
      return [ 0, 0, 0 ] if total.zero?
      [ total, weights.sum { |weight, x, _| weight * x } / total, weights.sum { |weight, _, y| weight * y } / total ]
    end

    # from its own first corner, or what is small and far would weigh nothing next to the numbers that tell where it is
    def weigh_area( ring )
      left, top = ring.first
      area = across = down = 0.0
      sides( ring ).each do |( x, y ), ( x_next, y_next )|
        x, y, x_next, y_next = x - left, y - top, x_next - left, y_next - top
        cross = x * y_next - x_next * y
        area += cross
        across += ( x + x_next ) * cross
        down += ( y + y_next ) * cross
      end
      area.zero? ? [ 0, 0, 0 ] : [ area.abs / 2, left + across / area / 3, top + down / area / 3 ]
    end

    def weigh_line( line )
      lengths = sides( line ).map { |from, to| away( from, to ) }
      total = lengths.sum
      return [ 0, 0, 0 ] if total.zero?
      [ total, *[ 0, 1 ].map { |axis| sides( line ).zip( lengths ).sum { |( from, to ), length| ( from[ axis ] + to[ axis ] ) / 2 * length } / total } ]
    end

    def sides( ring )
      ring.each_cons( 2 )
    end

    # whether the middle of the plane is in a part, and in none of its holes
    def around?( rings )
      rings.sum { |ring| sides( ring ).count { |( x, y ), ( x_next, y_next )| ( 0 < y ) != ( 0 < y_next ) && 0 < x - y * ( x_next - x ) / ( y_next - y ) } }.odd?
    end

    def closest( rings, x, y )
      rings.flat_map { |ring| sides( ring ).map { |side| closest_on( side, x, y ) } }.min_by { |point| away( point, [ x, y ] ) }
    end

    def closest_on( ( from, to ), x, y )
      across, down = to[ 0 ] - from[ 0 ], to[ 1 ] - from[ 1 ]
      length = across**2 + down**2
      way = length.zero? ? 0 : ( ( ( x - from[ 0 ] ) * across + ( y - from[ 1 ] ) * down ) / length ).clamp( 0, 1 )
      [ from[ 0 ] + way * across, from[ 1 ] + way * down ]
    end

    def away( from, to )
      Math.hypot( to[ 0 ] - from[ 0 ], to[ 1 ] - from[ 1 ] )
    end

    # the parts on the plane that touches the earth at a point, in meters from it to the east and to the north
    def on_plane( parts, center )
      longitude, latitude = center.map { |angle| radians( angle ) }
      sine, cosine = Math.sin( latitude ), Math.cos( latitude )
      parts.map do |rings|
        rings.map do |ring|
          ring.map do |corner|
            turn, height = radians( corner[ 0 ] ) - longitude, radians( corner[ 1 ] )
            facing = cosine * Math.cos( height ) * Math.cos( turn )
            scale = Place::EARTH * Math.sqrt( 2 / [ 1 + sine * Math.sin( height ) + facing, Float::EPSILON ].max )
            [ scale * Math.cos( height ) * Math.sin( turn ), scale * ( cosine * Math.sin( height ) - sine * Math.cos( height ) * Math.cos( turn ) ) ]
          end
        end
      end
    end

    def from_plane( x, y, center )
      way = Math.hypot( x, y )
      return center if way < 1e-6
      longitude, latitude = center.map { |angle| radians( angle ) }
      turn = 2 * Math.asin( [ way / 2 / Place::EARTH, 1 ].min )
      height = Math.asin( ( Math.cos( turn ) * Math.sin( latitude ) + y * Math.sin( turn ) * Math.cos( latitude ) / way ).clamp( -1, 1 ) )
      longitude += Math.atan2( x * Math.sin( turn ), way * Math.cos( latitude ) * Math.cos( turn ) - y * Math.sin( latitude ) * Math.sin( turn ) )
      [ ( degrees( longitude ) + 180 ) % 360 - 180, degrees( height ) ]
    end

    def on_sphere( longitude, latitude )
      longitude, latitude = radians( longitude ), radians( latitude )
      [ Math.cos( latitude ) * Math.cos( longitude ), Math.cos( latitude ) * Math.sin( longitude ), Math.sin( latitude ) ]
    end

    def radians( angle )
      angle * Math::PI / 180
    end

    def degrees( angle )
      angle * 180 / Math::PI
    end
end

#	outline.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
