# The map's back end: its files come in, and out, here, and its pins are on a map (PinsController)
class GazetteersController < ApplicationController
  before_action :require_admin
  before_action :set_gazetteer, only: %i[show publish destroy]
  include Reception

  def index
    # those that wait come first, then the last that came in
    @gazetteers = Gazetteer.includes( :places ).sort_by { |gazetteer| [ gazetteer.waiting? ? 0 : 1, -gazetteer.received_at.to_f ] }
    @log = MapFolder.lines
    @places = Place.standing.located.latest_first
  end

  # the file itself, back, as it came in
  def show
    give_back( MapFolder, @gazetteer.file_name, @gazetteer.sha256 )
  end

  def publish
    @gazetteer.publish
    redirect_to backend_map_path, notice: "Published."
  end

  def destroy
    @gazetteer.destroy!
    redirect_to backend_map_path, notice: "File deleted."
  end

  private
    def set_gazetteer
      @gazetteer = Gazetteer.find( params[ :id ] )
    end
end

#	gazetteers_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
