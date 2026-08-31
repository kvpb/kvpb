# A file of the map, read: the places in it. Maps are kept in four kinds of files: KML, which Google My Maps and Google Earth write; KMZ, the same in a zip file; GPX, which satellite navigation receivers write; GeoJSON, which Google gives the places saved on its maps back in. Only points are read, the rest is counted
class PlaceFile
  class Unreadable < StandardError; end

  EXTENSIONS = %w[ .kml .kmz .gpx .geojson .json ].freeze

  # what a place is, by the word its folder, its type or its file is named with
  KINDS = {
    "travel" => %w[ travel travels trip trips journey journeys voyage voyages reise reisen 旅行 旅 ],
    "visit" => %w[ visit visits visite visites besuch besuche 訪問 見学 ],
    "exploration" => %w[ exploration explorations erkundung erkundungen 探検 探索 ],
    "discovery" => %w[ discovery discoveries découverte découvertes entdeckung entdeckungen 発見 ]
  }.freeze

  # the names a piece of information goes by, among those a file is free to give it
  NAMES = {
    name: %w[ name title label nom titre titel ],
    kind: %w[ kind type category catégorie art kategorie ],
    description: %w[ description desc comment note notes text beschreibung ],
    date: %w[ date dates when time timestamp datum ],
    from: %w[ from start starts_on start_date begin du von ],
    to: %w[ to until end ends_on end_date au bis ]
  }.freeze

  Point = Struct.new( :name, :kind, :latitude, :longitude, :days, :description )

  # left_out: how many lines and shapes there are besides the points, and how many places without a position
  attr_reader :points, :left_out

  def initialize( file_name, bytes )
    @file_name = file_name
    @points = []
    @left_out = Hash.new( 0 )
    case File.extname( file_name ).downcase
    when ".kml" then read_kml( bytes )
    when ".kmz" then read_kml( unzip( bytes ) )
    when ".gpx" then read_gpx( bytes )
    else read_geojson( bytes )
    end
    raise Unreadable, "No place in this file." if @points.empty?
  end

  private
    def read_kml( bytes )
      xml( bytes, "kml" ).xpath( "//Placemark" ).each do |placemark|
        lines = placemark.xpath( ".//LineString | .//LinearRing[ not( ancestor::Polygon ) ] | .//Track" ).length
        shapes = placemark.xpath( ".//Polygon | .//Model" ).length
        leave_out( lines: lines, shapes: shapes )
        about = placemark.xpath( ".//ExtendedData//Data | .//ExtendedData//SimpleData" ).to_h { |datum| [ datum[ "name" ], ( datum.at_xpath( "value" ) || datum ).text ] }
        about = known( about )
        about[ :from ] ||= line( placemark, "./TimeSpan/begin" )
        about[ :to ] ||= line( placemark, "./TimeSpan/end" )
        about[ :date ] ||= line( placemark, "./TimeStamp/when" )
        about[ :name ] = line( placemark, "./name" ) || about[ :name ]
        about[ :description ] ||= line( placemark, "./description" )
        # the nearest folder tells first, then the one it is in, then the map
        about[ :folders ] = placemark.ancestors.filter_map { |folder| line( folder, "./name" ) if folder.element? }
        points = placemark.xpath( ".//Point" ).map { |point| line( point, "./coordinates" ).to_s.split( "," ).first( 2 ) }
        points << [] if points.empty? && lines + shapes == 0
        points.each { |longitude, latitude| add( latitude, longitude, about ) }
      end
    end

    # the map itself is the first KML file of a KMZ one, whatever its name
    def unzip( bytes )
      Zip::File.open_buffer( StringIO.new( bytes.b ) ) do |zip|
        entry = zip.find { |entry| entry.file? && entry.name.downcase.end_with?( ".kml" ) }
        raise Unreadable, "No map in this file." unless entry
        return entry.get_input_stream.read
      end
    rescue Zip::Error, Zlib::Error
      raise Unreadable, "Not a KMZ file."
    end

    def read_gpx( bytes )
      document = xml( bytes, "gpx" )
      leave_out( lines: document.xpath( "/gpx/trk | /gpx/rte" ).length )
      document.xpath( "/gpx/wpt" ).each do |point|
        link = point.at_xpath( "./link" )
        words = line( point, "./desc" ) || line( point, "./cmt" )
        words = [ words, "[#{ line( link, "./text" ) || link[ "href" ] }](#{ link[ "href" ] })" ].compact.join( "\n\n" ) if link && link[ "href" ].present?
        add( point[ "lat" ], point[ "lon" ], { name: line( point, "./name" ), kind: line( point, "./type" ), date: line( point, "./time" ), description: words } )
      end
    end

    def read_geojson( bytes )
      read_feature( JSON.parse( bytes.dup.force_encoding( "UTF-8" ).delete_prefix( "\uFEFF" ) ), {} )
    rescue JSON::ParserError, EncodingError
      raise Unreadable, "Not a GeoJSON file."
    end

    def read_feature( feature, about )
      return unless feature.is_a?( Hash )
      case feature[ "type" ]
      when "FeatureCollection" then Array( feature[ "features" ] ).each { |inner| read_feature( inner, about ) }
      when "GeometryCollection" then Array( feature[ "geometries" ] ).each { |inner| read_feature( inner, about ) }
      when "Feature"
        about = about_feature( feature[ "properties" ] )
        feature[ "geometry" ] ? read_feature( feature[ "geometry" ], about ) : add( nil, nil, about )
      when "Point" then add( *position( feature[ "coordinates" ] ), about )
      when "MultiPoint" then Array( feature[ "coordinates" ] ).each { |coordinates| add( *position( coordinates ), about ) }
      when "LineString", "MultiLineString" then leave_out( lines: 1 )
      when "Polygon", "MultiPolygon" then leave_out( shapes: 1 )
      end
    end

    # the longitude comes first in a file
    def position( coordinates )
      Array( coordinates ).first( 2 ).reverse
    end

    def about_feature( properties )
      return {} unless properties.is_a?( Hash )
      about = known( properties )
      saved = properties[ "location" ] || properties[ "Location" ]
      about[ :name ] ||= saved.values_at( "name", "Business Name", "address", "Address" ).find( &:present? ) if saved.is_a?( Hash )
      # what Google gives back is dated from the day the place was saved, not from the day anyone was there, and is at 0, 0 when it has no position
      about.merge!( date: nil, saved: true ) if properties.key?( "google_maps_url" ) || properties.key?( "Google Maps URL" )
      about
    end

    def known( properties )
      properties = properties.to_h { |name, value| [ name.to_s.downcase.strip, value ] }
      NAMES.transform_values { |names| names.filter_map { |name| properties[ name ].to_s.strip.presence unless properties[ name ].is_a?( Enumerable ) }.first }
    end

    def add( latitude, longitude, about )
      latitude, longitude = Float( latitude, exception: false ), Float( longitude, exception: false )
      nowhere = latitude.nil? || longitude.nil? || !latitude.between?( -90, 90 ) || !longitude.between?( -540, 540 ) || ( about[ :saved ] && latitude == 0 && longitude == 0 )
      return leave_out( nowhere: 1 ) if nowhere
      longitude = ( longitude + 180 ) % 360 - 180 unless longitude.between?( -180, 180 )
      # the date a name begins or ends with is the place's own, more than that at which its position was taken
      moment, name = WrittenDate.take_off( about[ :name ].to_s.squish )
      days = moment.to_date..moment.to_date if moment
      days ||= days_between( about[ :from ], about[ :to ], longitude ) || days( about[ :date ], longitude )
      @points << Point.new( Toponym.capitalize( name ).presence || Place.coordinates( latitude, longitude ), kind( about ), latitude, longitude, days, described( about[ :description ] ) )
    end

    def days_between( first, last, longitude )
      first, last = days( first, longitude ), days( last, longitude )
      return first || last unless first && last
      [ first.first, last.first ].min..[ first.last, last.last ].max
    end

    # a moment of universal time is on the day it was there, by the time zone its longitude is in
    def days( text, longitude )
      return WrittenDate.read_days( text ) unless text.to_s.strip.match?( /\A\d{4}-\d{2}-\d{2}T.*Z\z/i )
      moment = WrittenDate.read( text )
      return unless moment
      day = ( moment.utc + ( longitude / 15 ).round.hours ).to_date
      day..day
    end

    # the first of its own word, of its folders' names and of its file's that is one of a kind
    def kind( about )
      [ about[ :kind ], *about[ :folders ], File.basename( @file_name, ".*" ) ].each do |name|
        words = name.to_s.unicode_normalize( :nfc ).downcase.scan( /[[:alpha:]]+/ )
        found = KINDS.find { |_, known| known.intersect?( words ) }
        return found.first if found
      end
      nil
    end

    # Markdown or HTML, without its pictures: those of Google's maps are on Google's servers, which would then know who looks at the page
    def described( text )
      return if text.blank?
      page = Nokogiri::HTML5.fragment( Markdown.new( text, rank: 2 ).to_html )
      page.css( "img, picture, source" ).remove
      # what was around a picture, and holds nothing now
      page.css( "p, div, a, figure" ).select { |element| element.text.blank? }.each( &:remove )
      page.children.first.remove while page.children.first&.name == "br" || page.children.first&.text&.blank?
      page.to_html.strip.presence
    end

    def line( element, path )
      element.at_xpath( path )&.text&.strip.presence
    end

    def leave_out( counts )
      counts.each { |name, count| @left_out[ name.to_s ] += count if 0 < count }
    end

    def xml( bytes, root )
      document = Nokogiri::XML( bytes ) { |config| config.nonet }
      raise Unreadable, "Not a #{ root.upcase } file, or a damaged one." if document.root.nil? || document.errors.any?( &:fatal? )
      document.remove_namespaces!
      raise Unreadable, "Not a #{ root.upcase } file." unless document.root.name == root
      document
    end
end

#	place_file.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
