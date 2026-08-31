module ApplicationHelper
  # an image_tag for a photograph, its corners squircled by squircle_clip_controller.js. Its own controller is added to
  # whatever data-controller the caller gave, not put in place of it
  def photo_tag( source, options = {} )
    data = ( options[ :data ] || {} ).dup
    data[ :controller ] = [ data[ :controller ], "squircle-clip" ].compact_blank.join( " " )
    image_tag( source, options.merge( data: data ) )
  end

  def smart_quotes( text )
    sanitize( RubyPants.new( text.to_s ).to_html, tags: [] )
  end

  def smart_format( text )
    simple_format( RubyPants.new( text.to_s ).to_html )
  end

  def section_empty?( section )
    case section
    when :journal then !Article.published.exists?
    when :gallery then !Album.published.exists?
    when :hall_of_fame then !Honoree.published.exists?
    when :music, :films, :code, :map then true
    end
  end

  def current_section_suffix
    if controller_name == "articles"
      { label: "journal", label_ja: "ジャーナル", empty: section_empty?( :journal ) }
    elsif controller_name == "albums"
      { label: "gallery", label_ja: "ギャラリー", empty: section_empty?( :gallery ) }
    elsif controller_name == "pages" && action_name == "listen"
      { label: "music", empty: section_empty?( :music ) }
    elsif controller_name == "pages" && action_name == "watch"
      { label: "films", empty: section_empty?( :films ) }
    elsif controller_name == "pages" && action_name == "code"
      { label: "code", empty: section_empty?( :code ) }
    elsif controller_name == "pages" && action_name == "map"
      { label: "map", empty: section_empty?( :map ) }
    elsif %w[messages milestones skills photo_dwells photo_dwell_events].include?( controller_name )
      { label: "back end", empty: false }
    end
  end

  # Which part of the site a page is in, by the names of Setting::PARTS — nothing for a page that is in none of them: the front, the search, the back end's own pages, an error
  def current_part
    case controller_name
    when "articles" then "journal"
    when "albums", "prints", "photos", "passages" then "gallery"
    when "pages" then { "listen" => "records", "watch" => "videos", "code" => "code", "map" => "map" }[ action_name ]
    end
  end

  # Where the word mark leads: the front of the site, or, in a part that Karl has set so from the back end (Setting#wordmark_stays_in), the front of that part
  def wordmark_destination
    part = current_part
    return root_path unless part && Setting.current.wordmark_stays_in?( part )
    { "journal" => read_path, "gallery" => see_path, "records" => listen_path, "videos" => watch_path, "code" => code_path, "map" => map_path }.fetch( part )
  end

  # Whether the navigation's drawer closes by itself on a page, once its header has left the window, instead of only by hand, with Escape: as the back end has set the part the page is in (Setting#nav_closes_itself_in), the part about Karl, the front of the site, being the one that is not set, to begin with — and always on a page that is in none of the parts
  def nav_closes_itself?
    part = current_part || ( "about" if controller_name == "pages" && action_name == "gettoknowandcontact" )
    part.nil? || Setting.current.nav_closes_itself_in?( part )
  end
end

#	application_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
