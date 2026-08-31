# The pins of the map, in its back end: Karl sticks some in by hand here, and moves or describes those that the gallery's photographs stuck in by themselves (GalleryPlaces). What a file tells is changed in the file
class PinsController < ApplicationController
  before_action :require_admin
  before_action :set_place, only: %i[edit update destroy]

  def new
    @place = Place.new( origin: "hand" )
  end

  def create
    @place = Place.new( origin: "hand" )
    stick
  end

  def edit
  end

  def update
    return head( :forbidden ) if @place.origin == "file"
    stick
  end

  # one of the gallery's isn't taken away, as it would be back within the hour, but may be moved, and out of the map too
  def destroy
    return head( :forbidden ) unless @place.origin == "hand"
    @place.destroy!
    FetchPlacesJob.perform_later
    stuck
  end

  private
    def set_place
      @place = Place.find( params[ :id ] )
      @mark = "mark_#{ @place.identifier }"
    end

    # one of the gallery's that is described is Karl's own from then on, as if the pin had been stuck in by hand: it stays whatever becomes of its photographs, and its name and its days, which they told until then, are changed here
    # (Karl, 2026-12-25: "if the object has been created automatically from data in a database, entering a description would then maintain it manually regardless of the fate of the data of the object.")
    def stick
      # @place.assign_attributes( params.expect( place: @place.origin == "hand" ? %i[ name kind days spot ] : %i[ kind spot ] ) )
      written = params.expect( place: %i[ name kind days spot description ] )
      @place.origin = "hand" if @place.origin == "gallery" && written[ :description ].present?
      @place.assign_attributes( @place.origin == "hand" ? written : written.except( :name, :days ) )
      if @place.origin == "hand"
        @place.identifier = Place.identifier_for( @place.name.to_s, Place.where.not( id: @place.id ).distinct.pluck( :identifier ).to_set )
        look_for_it if @place.name.present? && @place.spot.blank?
      end
      return render( @place.persisted? ? :edit : :new, formats: :html, status: :unprocessable_entity ) unless @place.save
      FetchPlacesJob.perform_later
      stuck
    end

    # a name alone is enough, when OpenStreetMap knows it: its pin goes where one of the gallery's would
    def look_for_it
      nominatim = Nominatim.new
      found = nominatim.search( @place.name ).first
      @place.whereabouts = nominatim.aim( found ) if found
    rescue Nominatim::Silent => error
      Rails.logger.warn( "The map couldn't ask where a place is: #{ error.message }" )
    end

    # the pin on the map as it is now, an empty form for the next, and the list of those that are nowhere yet, while the map stays where it is
    def stuck
      respond_to do |format|
        format.turbo_stream { render :stuck }
        format.html { redirect_to backend_map_path }
      end
    end
end

#	pins_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
