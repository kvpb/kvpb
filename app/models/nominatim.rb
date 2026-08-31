require "net/http"

# OpenStreetMap's index of the world, which tells where a place is, and in which town a position is. It asks of whoever uses it to say who they are, to ask no more than once a second, and to keep the answers: https://operations.osmfoundation.org/policies/nominatim/
class Nominatim
  class Silent < StandardError; end

  ADDRESS = "https://nominatim.openstreetmap.org"
  AGENT = "kvpb.fr map"
  PACE = 1.1 # seconds from a question to the next
  TOWN = 10 # the scale at which the answer is a town, not a street nor a country

  # id: what it is there, as "R2202162" ; names: every one it goes by ; weight: how well known it is, from 0 to 1 ; width: how far apart, in meters, the two ends of it are
  Found = Struct.new( :id, :names, :latitude, :longitude, :weight, :width, keyword_init: true ) do
    # whether it is called so: the words of one are all in those of the other, "Roma Termini" being "stazione di Roma Termini"
    def called?( name )
      asked = Nominatim.words( name )
      names.any? { |one| Nominatim.words( one ).then { |its| its.any? && ( ( asked - its ).empty? || ( its - asked ).empty? ) } }
    end

    def called_exactly?( name )
      names.any? { |one| Nominatim.words( one ).sort == Nominatim.words( name ).sort }
    end

    def position
      [ latitude, longitude ]
    end
  end

  # the words of a name without their accents nor their capitals
  def self.words( name )
    name.unicode_normalize( :nfkd ).gsub( /\p{Mn}/, "" ).downcase.scan( /[\p{L}\p{N}]+/ )
  end

  # the places that answer to a name, the best known first
  def search( name )
    ask( "/search", q: name, limit: 10, namedetails: 1 ).map { |answer| found( answer ) }
  end

  # the town a position is in, as it is written there, "Firenze, Italia", and what it is ; nothing where there is no town
  def town( latitude, longitude )
    answer = ask( "/reverse", lat: latitude, lon: longitude, zoom: TOWN )
    address = answer[ "address" ].to_h
    town = address.values_at( "city", "town", "village", "municipality" ).compact.first
    [ [ town, address[ "country" ] ].compact.join( ", " ), found( answer ) ] if town
  end

  # the latitude and the longitude its pin goes at, by its outline, drawn no finer than a pin tells
  def aim( found )
    outline = ask( "/lookup", osm_ids: found.id, polygon_geojson: 1, polygon_threshold: [ found.width / 200_000_000, 0.005 ].min.round( 7 ) ).first&.fetch( "geojson", nil )
    outline && Outline::SHAPES.include?( outline[ "type" ] ) ? Outline.new( outline ).aim : found.position
  end

  private
    def found( answer )
      south, north, west, east = answer[ "boundingbox" ].map( &:to_f )
      names = [ answer[ "name" ], *answer[ "namedetails" ].to_h.values ].compact.flat_map { |name| name.split( /\s*[;\/]\s*/ ) }.compact_blank.uniq
      Found.new( id: "#{ answer[ "osm_type" ].to_s.first.to_s.upcase }#{ answer[ "osm_id" ] }", names: names, latitude: answer[ "lat" ].to_f, longitude: answer[ "lon" ].to_f, weight: answer[ "importance" ].to_f, width: Place.distance( [ south, west ], [ north, east ] ) )
    end

    def ask( path, **question )
      wait
      address = URI( ADDRESS + path )
      address.query = URI.encode_www_form( **question, format: "jsonv2" )
      answer = Net::HTTP.start( address.host, address.port, use_ssl: true, open_timeout: 10, read_timeout: 20 ) { |http| http.get( address.request_uri, "User-Agent" => AGENT ) }
      raise Silent, "OpenStreetMap answered #{ answer.code }." unless answer.is_a?( Net::HTTPSuccess )
      JSON.parse( answer.body )
    rescue SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError, EOFError, Net::ProtocolError, JSON::ParserError => error
      raise Silent, error.message
    end

    def wait
      now = Process.clock_gettime( Process::CLOCK_MONOTONIC )
      sleep( [ @asked + PACE - now, 0 ].max ) if @asked
      @asked = Process.clock_gettime( Process::CLOCK_MONOTONIC )
    end
end

#	nominatim.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
