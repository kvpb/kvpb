class Photo < ApplicationRecord
  include WebImage

  belongs_to :album
  has_one_attached :image do |attachable|
    attachable.variant :web, **WebImage::WEB, preprocessed: true
    attachable.variant :thumbnail, **WebImage::THUMBNAIL, preprocessed: true
  end
  has_many :dwell_events, class_name: "PhotoDwellEvent", dependent: :destroy
  # The place of the map it was taken at. The map fetches it by itself (GalleryPlaces), and again each time where or when a photograph was taken changes
  has_one :sighting, dependent: :delete
  after_update -> { Sighting.where( photo: self ).delete_all }, if: -> { saved_change_to_latitude? || saved_change_to_longitude? }
  after_commit -> { FetchPlacesJob.perform_later }, if: -> { destroyed? || saved_changes.keys.intersect?( %w[ album_id place latitude longitude taken_at ] ) }

  validates :position, presence: true

  # A photograph's own title, if it has one — Karl's words for it, shown under it wherever it is shown by itself, whatever album it is in. Stripped, and blank is none
  normalizes :title, with: ->( title ) { title.strip.presence }

  # What Karl has marked as a featured work — a photograph, whatever album it is in — which, as soon as there are any, make the gallery's first
  # page, where a guest lands, with no title, under the map: each shown there by itself, as well as in its album and on the page of that album's year
  scope :featured, -> { where( featured: true ) }

  # Where Karl put it on the podium of its album by hand, 1 to 5 — see Album#podium — or nothing, which leaves it to what visitors have looked at longest. A place is one photograph's within its album
  validates :podium_place, inclusion: { in: 1..Album::PODIUM }, allow_nil: true
  validates :podium_place, uniqueness: { scope: :album_id }, allow_nil: true

  # Puts this photograph at a place of its album's podium by hand, taking the place from whichever photograph had it; nothing, or blank, hands it back to the automatic order
  def place_on_podium!( place )
    place = place.presence&.to_i
    transaction do
      album.photos.where( podium_place: place ).where.not( id: id ).update_all( podium_place: nil ) if place
      update!( podium_place: place )
    end
  end

  # The small square the map of the years shows of this photograph — its middle, cut square, with the notice of copyright
  # on it like every other picture the site shows
  def thumbnail
    return web_image unless image.attached? && image.variable?
    image.variant( :thumbnail )
  end

  # How wide and how tall web_image will be, worked out from what Active Storage already knows of the original rather than
  # by opening it — so a page can tell the browser how much room each picture will take before any of them has been
  # fetched, which is what lets it hold back the ones nobody has scrolled to yet. Nil when nothing is known of the original
  def web_size
    return nil unless image.attached?
    width, height = image.blob.metadata.values_at( "width", "height" )
    return nil unless width.to_i.positive? && height.to_i.positive?
    scale = [ WebImage::WEB[ :resize_to_limit ].first.to_f / [ width, height ].max, 1 ].min
    [ ( width * scale ).round, ( height * scale ).round ]
  end

  # Reads every EXIF-derivable field off the image's own blob and writes whichever fields aren't
  # currently overridden — same open-blob/EXIFR::JPEG pattern Print#exif already established. A
  # photo with no readable EXIF (a screenshot, a scan) just keeps those fields blank rather than
  # raising; EXIFR::MalformedJPEG is the one error EXIFR itself raises for that case
  def refresh_from_exif!
    data = exif_data
    attrs = {}
    attrs[ :taken_at ] = data&.date_time_original unless taken_at_overridden?
    attrs[ :author ] = data&.artist unless author_overridden?
    attrs[ :camera ] = camera_from( data ) unless camera_overridden?
    attrs[ :lens ] = data&.lens_model unless lens_overridden?
    unless place_overridden?
      attrs[ :latitude ] = data&.gps&.latitude
      attrs[ :longitude ] = data&.gps&.longitude
      attrs[ :place ] = nil if data&.gps.nil?
    end
    update!( attrs )

    PhotoGeocodeJob.perform_later( id ) if !place_overridden? && latitude.present? && longitude.present?
  end

  # A field submitted blank means "go back to automatic" — its own override flag clears here, and
  # the refresh_from_exif! call right after fills it back in from the blob's own EXIF, still present
  # regardless of what's been overridden in the past. A field submitted with a value is the override
  # itself, stored as-is
  def apply_manual_fields!( fields )
    attrs = {}
    %i[ taken_at author place camera lens ].each do |field|
      value = fields[ field ]
      overridden = value.present?
      attrs[ field ] = value if overridden
      attrs[ :"#{ field }_overridden" ] = overridden
    end
    update!( attrs )
    refresh_from_exif!
  end

  # Never trusts the value handed in — a visitor's own browser reports its own dwell time, so it's
  # clamped to a plausible single-visit range regardless of what's claimed, before an atomic
  # increment (not a read-modify-write) folds it into the one running total this photo keeps. The
  # same clamped number is also logged as its own anonymous PhotoDwellEvent — still no visitor
  # identity, just a photo/seconds/timestamp row — so an implausible burst can be spotted and, if
  # it turns out to be a bot, deleted by hand later without touching anything else
  def record_dwell!( seconds )
    clamped = seconds.to_f.clamp( 0, 300 )
    increment!( :dwell_seconds, clamped )
    dwell_events.create!( seconds: clamped )
  end

  private
    def camera_from( data )
      [ capitalized_make( data&.make ), data&.model ].compact.join( " " ).presence
    end

    # A maker's name, written as a name is: a phone says "samsung", and it is a proper noun
    def capitalized_make( make )
      make = make.to_s.strip
      ( make == make.downcase ? make.capitalize : make ).presence
    end
end

#	photo.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
