class Album < ApplicationRecord
  has_many :photos, -> { order( :position ) }, dependent: :destroy
  has_many :passages, -> { order( :position ) }, dependent: :destroy
  # The photograph chosen by hand to stand for this album on the map of the years — see YearMap. One of its own, or none
  belongs_to :map_photo, class_name: "Photo", optional: true
  has_one_attached :cover_photo do |attachable|
    attachable.variant :web, **WebImage::WEB
  end

  before_validation :assign_identifier, if: -> { identifier.blank? }

  validates :identifier, presence: true, uniqueness: true
  validate :map_photo_belongs_to_album, if: -> { map_photo_id.present? }

  scope :published, -> { where.not( published_at: nil ).where( published_at: ..Time.current ).order( taken_until: :desc ) }
  scope :draft, -> { where( published_at: nil ) }
  # An album belongs to the year of its most recent photograph: the date the gallery already sorts by. One with no date at
  # all belongs to no year, and is undated
  scope :in_year, ->( year ) { where( taken_until: Date.new( year, 1, 1 )..Date.new( year, 12, 31 ) ) }
  scope :undated, -> { where( taken_until: nil ) }
  scope :listed_on_map, -> { where( map_listed: true ) }
  # What Karl has marked as a featured work — which, as soon as there are any, make the gallery's first page, where a guest lands, with
  # no title, under the map: shown there as well as on the page of their year and in their album
  scope :featured, -> { where( featured: true ) }

  def to_param
    identifier
  end

  def published?
    published_at.present? && published_at <= Time.current
  end

  # What stands for the album as a picture: a cover photo uploaded for it if there is one, else its first photograph —
  # either way as it is shown anywhere else on the site, never as it came, so the notice of copyright is on it too
  def cover
    return ( cover_photo.variable? ? cover_photo.variant( :web ) : cover_photo ) if cover_photo.attached?
    photos.first&.web_image
    # photos.first&.image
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

  # The actual first and last dates, not a month collapsed down to hide them — same %B %-d, %Y
  # Print#exif's own original_date already displays elsewhere, so a date reads the same precision
  # everywhere on the site rather than the gallery alone rounding off to a month
  def captured_period_label
    return nil if taken_from.blank? || taken_until.blank?
    return taken_from.strftime( "%B %-d, %Y" ) if taken_from == taken_until
    "#{ taken_from.strftime( '%B %-d, %Y' ) } – #{ taken_until.strftime( '%B %-d, %Y' ) }"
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
