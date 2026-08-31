# The map's places that come from the gallery, fetched when something has changed there, as soon as the site runs, and every hour for the albums that come out on their own date
class FetchPlacesJob < ApplicationJob
  queue_as :default
  limits_concurrency to: 1, key: "places", duration: 1.hour # OpenStreetMap is asked one question at a time

  def perform
    GalleryPlaces.new.fetch
    # the small pictures of a place are made here one by one, not all at once for the first visitor who opens it
    there = Sighting.published
    Photo.where( id: there.select( :photo_id ) ).or( Photo.where( album_id: there.select( :album_id ) ) ).with_attached_image.find_each do |photo|
      photo.thumbnail.processed if photo.image.attached? && photo.image.variable?
    rescue StandardError => error
      Rails.logger.warn( "No small picture of photograph #{ photo.id }: #{ error.message }" )
    end
  end
end

#	fetch_places_job.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
