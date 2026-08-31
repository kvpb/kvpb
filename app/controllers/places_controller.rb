# The map, as a visitor reads it: the places Karl has been to, the latest first, all of them on the map and in the list (Karl, 2026-12-25: "One single endless webpage is better than later and earlier buttons.")
class PlacesController < ApplicationController
  before_action :redirect_if_empty

  # the map is centred on the place its address tells, if it tells one, and the photograph of that place its address tells, if it tells one that is there, is in its stead
  def index
    @places = places
    @place = @places.find_by!( identifier: params[ :position ].to_s ) if params[ :position ].present?
    @photo = @place.photos_published.find_by( id: params[ :photo ].to_s ) if @place && params[ :photo ].present? && helpers.map_photos?
    # it is asked for by itself, and so is the map that comes back: the rest of the page is there
    render partial: "photo", locals: { place: @place, photo: @photo, file: @gazetteer&.id } if turbo_frame_request_id == "map_photo"
  end

  private
    # Karl may have a look at those of a file before they come out
    def places
      @gazetteer = Gazetteer.find( params[ :file ] ) if params[ :file ].present? && admin?
      ( @gazetteer ? Place.where( gazetteer: @gazetteer ) : Place.published ).latest_first
    end

    def redirect_if_empty
      redirect_to root_path if helpers.section_empty?( :map ) && !admin?
    end
end

#	places_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
