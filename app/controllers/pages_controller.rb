class PagesController < ApplicationController
  # before_action :redirect_if_section_empty, only: %i[listen watch code map]
  # before_action :redirect_if_section_empty, only: %i[listen watch map]
  before_action :redirect_if_section_empty, only: %i[listen watch]

  def listen
  end

  def watch
  end

  # the code part has its own (RepositoriesController)
  # def code
  # end

  # the map has its own (PlacesController)
  # def map
  # end

  def gettoknowandcontact
    # @milestones = Milestone.chronological_with_gaps
    # the timeline and the lists are written in the code (Resume)
    @milestones = Milestone.chronological_with_gaps( Resume.milestones )
    @message = Message.new
    @profile_photo = Setting.current.profile_photo
    # @skills_by_category = Skill.ordered.group_by( &:category )
    @skills_by_category = Resume.skills_by_category
  end

  # answers the find overlay only: it asks over XHR and draws the cards itself, so there is no results page to land on
  def search
    return redirect_to root_path unless request.xhr?

    render partial: "pages/search_results", locals: { results: Search.new( params[ :q ] ).results }
  end

  private
    def redirect_if_section_empty
      section = { "listen" => :music, "watch" => :films, "code" => :code, "map" => :map }.fetch( action_name )
      redirect_to root_path if helpers.section_empty?( section ) && !admin?
    end
end

#	pages_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
