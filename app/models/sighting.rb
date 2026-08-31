# A photograph of the gallery, taken at a place of the map, by the words the gallery had for that place then, or by none, or an album, which is there as a whole
class Sighting < ApplicationRecord
  belongs_to :photo, optional: true
  belongs_to :album, optional: true
  belongs_to :place

  validates :photo, presence: true, unless: :album

  scope :of_photos, -> { where.not( photo_id: nil ) }
  scope :of_albums, -> { where.not( album_id: nil ) }
  # those of the albums that are out
  scope :published, -> { Album.published.unscope( :order ).select( :id ).then { |albums| where( photo_id: Photo.where( album_id: albums ).select( :id ) ).or( where( album_id: albums ) ) } }
end

#	sighting.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
