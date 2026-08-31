class YearCoversController < ApplicationController
  before_action :require_admin
  before_action :set_page

  # Makes one photograph the picture of a page of the gallery — a year, the featured works or the albums with no date — on the map of the years, in place of whichever it was
  def update
    cover = YearCover.find_or_initialize_by( year: @year )
    cover.photo = Photo.find( params.require( :photo_id ) )

    if cover.save
      redirect_back_or_to helpers.gallery_page_path( @page ), notice: "Picture of #{ helpers.gallery_page_title( @page ) } on the map set."
    else
      redirect_back_or_to helpers.gallery_page_path( @page ), alert: cover.errors.full_messages.to_sentence
    end
  end

  # Puts the page back to the picture visitors have looked at longest
  def destroy
    YearCover.of( @page )&.destroy
    redirect_back_or_to helpers.gallery_page_path( @page ), notice: "Picture of #{ helpers.gallery_page_title( @page ) } on the map is the most looked at again."
  end

  private
    # A year, "OUTATIME" or "featured"; anything else is no page of the gallery at all
    def set_page
      @page = page_named( params[ :year ] )
      raise ActiveRecord::RecordNotFound unless @page.is_a?( Symbol ) || @page.positive?
      @year = YearCover.key_of( @page )
    end

    def page_named( name )
      case name
      when YearMap::SOMETIME.to_s then YearMap::SOMETIME
      when YearMap::FEATURED.to_s then YearMap::FEATURED
      else name.to_i
      end
    end
end

#	year_covers_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
