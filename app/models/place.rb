# A place Karl has been to: one that a file of the map tells of, one that the gallery's photographs were taken at (GalleryPlaces), or one Karl put a pin in by hand, which one of the gallery's becomes once Karl has described it (PinsController)
class Place < ApplicationRecord
  ORIGINS = %w[ file gallery hand ].freeze
  EARTH = 6_371_009 # meters from its middle to its face

  belongs_to :gazetteer, optional: true
  has_many :sightings, dependent: :delete_all
  has_many :photos, through: :sightings
  has_many :albums, through: :sightings

  # normalizes :kind, with: ->( kind ) { kind.presence }
  normalizes :kind, :description, with: ->( words ) { words.strip.presence }

  validates :name, :identifier, presence: true
  validates :kind, inclusion: { in: PlaceFile::KINDS.keys }, allow_nil: true
  validates :origin, inclusion: { in: ORIGINS }
  validates :gazetteer, presence: true, if: -> { origin == "file" }
  # the gallery's may be nowhere yet
  validate -> { errors.add( :base, "It has no position on the earth: the pin goes where the map is clicked." ) }, unless: -> { lost? || ( latitude&.between?( -90, 90 ) && longitude&.between?( -180, 180 ) ) }
  validate -> { errors.add( :days, "aren’t a date, or two" ) }, if: -> { @days.present? && starts_on.nil? }

  scope :located, -> { where.not( latitude: nil ) }
  # those of the files that are out, those put by hand, which are out as soon as they are made, and those of the gallery's albums that are out
  scope :standing, -> { where( gazetteer: Gazetteer.published ).or( where( origin: "hand" ) ).or( where( id: Sighting.published.select( :place_id ) ) ) }
  # what visitors see. The gallery's are among them, so the map opens by itself (Karl, 2026-12-25: "the gallery already exhibits some of my photos from different places, it should have been enabled automatically too"), unless the back end hides them
  scope :published, -> { standing.located.where( origin: Setting.current.choice( :map_gallery ) == "shown" ? ORIGINS : ORIGINS - %w[ gallery ] ) }
  # those without a date come last, as their files give them
  scope :latest_first, -> { order( Arel.sql( "places.ends_on IS NULL, places.ends_on DESC, places.starts_on DESC, places.gazetteer_id, places.position, places.id" ) ) }

  # an address none of these has, from a name; one that isn't in Latin letters stays in its own
  def self.identifier_for( name, identifiers )
    base = name.match?( /[\p{L}&&[^\p{Latin}]]/ ) ? name.unicode_normalize( :nfkc ).downcase.scan( /[\p{L}\p{M}\p{N}]+/ ).join( "-" ) : name.parameterize
    base = "place" if base.empty?
    candidate = base
    suffix = 1
    candidate = "#{ base }-#{ suffix += 1 }" while identifiers.include?( candidate )
    identifiers << candidate
    candidate
  end

  # a position as ISO 6709 has it read by people: 37°17′55″N 113°1′35″W
  def self.coordinates( latitude, longitude )
    [ [ latitude, "N", "S" ], [ longitude, "E", "W" ] ].map do |angle, above, below|
      minutes, seconds = ( angle.abs * 3600 ).round.divmod( 60 )
      degrees, minutes = minutes.divmod( 60 )
      "#{ degrees }°#{ minutes }′#{ seconds }″#{ angle < 0 ? below : above }"
    end.join( " " )
  end

  # how far two positions are from one another, in meters, by the shortest way over the earth
  def self.distance( from, to )
    from, to = [ from, to ].map { |position| position.map { |angle| angle * Math::PI / 180 } }
    half = Math.sin( ( to[ 0 ] - from[ 0 ] ) / 2 )**2 + Math.cos( from[ 0 ] ) * Math.cos( to[ 0 ] ) * Math.sin( ( to[ 1 ] - from[ 1 ] ) / 2 )**2
    2 * EARTH * Math.asin( Math.sqrt( [ half, 1 ].min ) )
  end

  def whereabouts
    [ latitude, longitude ]
  end

  def whereabouts=( position )
    self.latitude, self.longitude = position
  end

  # its position and its days as a hand writes them, in the back end's form: "48.8584, 2.2945", "07.14.2019-07.20.2019"
  def spot
    @spot || whereabouts.compact.join( ", " )
  end

  def spot=( text )
    @spot = text.to_s.strip
    numbers = @spot.scan( /[+-]?\d+(?:\.\d+)?/ ).map( &:to_f )
    self.whereabouts = numbers.length == 2 ? numbers : [ nil, nil ]
  end

  def days
    @days || dates_label( "en" )
  end

  def days=( text )
    @days = text.to_s.strip
    period = WrittenDate.read_days( @days )
    self.starts_on, self.ends_on = period&.first, period&.last
  end

  def coordinates
    self.class.coordinates( latitude, longitude ) if latitude
  end

  def lost?
    origin == "gallery" && latitude.nil? && longitude.nil?
  end

  # what is written next to its pin: the map itself shows what the rest of the name says, "pont de l'Archevêché, Paris, France", but in a file, whose names are its own
  def label
    # origin == "gallery" ? name.split( /\s*,\s*/ ).first : name
    origin == "file" ? name : name.split( /\s*,\s*/ ).find( &:present? ) || name
  end

  # its photographs, those of the albums that are out, the latest first: those taken there, or, where there is none, those of the albums that are there as a whole
  def photos_published
    taken_there = photos.merge( Sighting.published )
    shown = taken_there.any? ? taken_there : Photo.where( album: albums.merge( Album.published.unscope( :order ) ) )
    shown.includes( :album, image_attachment: :blob ).order( taken_at: :desc, id: :desc )
  end

  # the albums that are there as a whole, the latest first: one without a title is seen by its photographs alone
  def albums_published
    albums.merge( Album.published ).where.not( title: [ nil, "" ] )
  end

  # what its file or Karl tells of it, without the HTML it may be in
  def text
    Nokogiri::HTML5.fragment( description.to_s ).text
  end

  # its days as Karl writes them (2026-12-25: "I much prefer '07.14.2019-07.20.2019'"), in the order each language puts them in: a month or a year when they are whole, and two of either when there is more than one
  FORMATS = { "en" => %w[ %Y %m.%Y %m.%d.%Y ], "fr" => %w[ %Y %m.%Y %d.%m.%Y ], "de" => %w[ %Y %m.%Y %d.%m.%Y ], "ja" => %w[ %Y %Y.%m %Y.%m.%d ] }.freeze

  def dates_label( language = Current.language || "en" )
    return if starts_on.nil?
    year, month, day = FORMATS.fetch( language )
    format = day
    format = month if starts_on == starts_on.beginning_of_month && ends_on == ends_on.end_of_month
    format = year if starts_on == starts_on.beginning_of_year && ends_on == ends_on.end_of_year
    [ starts_on, ends_on ].map { |date| date.strftime( format ) }.uniq.join( "-" )
  end

  def to_param
    identifier
  end
end

#	place.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
