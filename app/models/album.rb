class Album < ApplicationRecord
  include ManualTranslation

  # The photographs a Cover Flow shows of an album, five at most — see #podium
  PODIUM = 5

  has_many :photos, -> { order( :position ) }, dependent: :destroy
  has_many :passages, -> { order( :position ) }, dependent: :destroy
  has_one :sighting, dependent: :delete
  # The photograph chosen by hand to stand for this album on the map of the years — see YearMap. One of its own, or none
  belongs_to :map_photo, class_name: "Photo", optional: true
  has_one_attached :cover_photo do |attachable|
    attachable.variant :web, **WebImage::WEB
  end

  before_validation :assign_identifier, if: -> { identifier.blank? }
  # The map shows the places of the albums that are out, and of no other. The one Karl has written for an album is that of its photographs that have none too
  after_update_commit -> { FetchPlacesJob.perform_later }, if: -> { saved_change_to_published_at? || saved_change_to_location? }

  validates :identifier, presence: true, uniqueness: true
  validate :map_photo_belongs_to_album, if: -> { map_photo_id.present? }

  scope :published, -> { where.not( published_at: nil ).where( published_at: ..Time.current ).order( taken_until: :desc ) }
  scope :draft, -> { where( published_at: nil ) }
  # An album belongs to the year of its most recent photograph: the date the gallery already sorts by. One with no date at
  # all belongs to no year
  scope :in_year, ->( year ) { where( taken_until: Date.new( year, 1, 1 )..Date.new( year, 12, 31 ) ) }
  scope :with_no_date, -> { where( taken_until: nil ) }
  scope :listed_on_map, -> { where( map_listed: true ) }

  def to_param
    identifier
  end

  def published?
    published_at.present? && published_at <= Time.current
  end

  # What stands for the album as a picture: a cover photo uploaded for it if there is one, else the first on its podium —
  # either way as it is shown anywhere else on the site, never as it came, so the notice of copyright is on it too
  def cover
    return ( cover_photo.variable? ? cover_photo.variant( :web ) : cover_photo ) if cover_photo.attached?
    podium.first&.web_image
    # photos.first&.web_image
    # photos.first&.image
  end

  # The photographs an album is shown by, five at most, as on a podium: the first in the middle of its Cover Flow, the second to its left, the third to its right, the fourth and the fifth behind them. Those Karl placed by hand
  # stand where he put them; the places left go to the photographs visitors have looked at longest, the order of the album breaking a tie — so an album nobody has looked at yet is shown by its first photographs, as it runs
  def podium
    by_hand, rest = photos.to_a.partition( &:podium_place )
    places = Array.new( PODIUM )
    by_hand.each { |photo| places[ photo.podium_place - 1 ] = photo }
    rest = rest.each_with_index.sort_by { |photo, index| [ -photo.dwell_seconds, index ] }.map( &:first )
    places.map { |photo| photo || rest.shift }.compact
  end

  # Where a photograph stands on the podium, 1 to 5, or nothing if it is not on it
  def podium_rank( photo )
    index = podium.index( photo )
    index && index + 1
  end

  # The album read as one continuous piece, the way a photo essay actually runs: photos and written
  # passages in a single top-to-bottom flow rather than a block of prose followed by a contact
  # sheet. Both share one position space instead of each keeping its own, so a passage needs no
  # renumbering of the photos around it to slot between them — and at equal position the passage
  # comes first, which is what makes "passage at 3" mean "what introduces photo 3". A passage
  # numbered past the last photo simply lands at the end, closing the album, with no special case
  # needed for it
  def sequence
    ( passages.to_a + photos.to_a ).sort_by { |item| [ item.position, item.is_a?( Passage ) ? 0 : 1, item.id ] }
  end

  # The album's own date isn't typed in — it's the span the photos themselves already carry, oldest
  # shot to most recent, so it stays honest to when the pictures were actually taken rather than
  # whenever they happened to get uploaded here. Each Photo's own taken_at is already resolved
  # (EXIF-read or manually overridden, Photo#refresh_from_exif! doesn't distinguish the two here) by
  # the time this runs, so this only ever aggregates already-computed dates, never re-reads EXIF
  # itself
  def refresh_captured_period!
    dates = photos.where.not( taken_at: nil ).pluck( :taken_at ).map( &:to_date )
    update!( taken_from: dates.min, taken_until: dates.max )
  end

  # Where the album is, as a whole: where Karl has written, or else, by itself, in the smallest area most of its photographs were taken in (Karl, 2026-12-25: "I remember I wanted to set a location to an entire album, the object of the album. The album Roma 2025 for example should be localized in Roma.")
  def place
    location.presence || area
  end

  # By the photographs' own words: "ponte Umberto I, Roma, Italia" is in "Roma, Italia", which is in "Italia". Two areas that each have more than half of them are one in the other
  def area
    places = photos.filter_map { |photo| photo.place.presence&.split( /\s*,\s*/ ) }
    areas = places.flat_map { |words| words.each_index.map { |i| words.drop( i ) } }.tally
    areas.select { |_, count| places.size < 2 * count }.keys.max_by( &:length )&.join( ", " )
  end

  # Albums are made and unmade as pictures are put together and taken away: one with no photograph, no passage and no description is nothing any more.
  # Whether taking this photograph away would leave it so, in which case nothing of the album is to remain
  def nothing_without?( photo )
    photos.where.not( id: photo.id ).none? && passages.none? && description.blank?
  end

  # The actual first and last dates, not a month collapsed down to hide them — same %B %-d, %Y
  # Print#exif's own original_date already displays elsewhere, so a date reads the same precision
  # everywhere on the site rather than the gallery alone rounding off to a month. A range is written from the oldest to the most recent, "from March 5, 2024 to March 20, 2024", as he asked for it
  def captured_period_label
    return nil if taken_from.blank? || taken_until.blank?
    # return taken_from.strftime( "%B %-d, %Y" ) if taken_from == taken_until
    return manually_translate_date( taken_from ) if taken_from == taken_until
    # "from #{ taken_from.strftime( '%B %-d, %Y' ) } to #{ taken_until.strftime( '%B %-d, %Y' ) }"
    manually_translate( "from %{first} to %{last}" ) % { first: manually_translate_date( taken_from ), last: manually_translate_date( taken_until ) }
  end

  private
    def map_photo_belongs_to_album
      errors.add( :map_photo, "must be one of this album's own photographs" ) unless photos.exists?( id: map_photo_id )
    end

    def assign_identifier
      base = title.present? ? title.parameterize : SecureRandom.alphanumeric( 8 ).downcase
      candidate = base
      suffix = 1
      while Album.where( identifier: candidate ).where.not( id: id ).exists?
        suffix += 1
        candidate = "#{base}-#{suffix}"
      end
      self.identifier = candidate
    end
end

#	album.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
