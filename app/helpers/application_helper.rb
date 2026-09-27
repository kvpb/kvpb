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

  def format_dwell( seconds )
    total = seconds.to_i
    "%dm %02ds" % [ total / 60, total % 60 ]
  end

  # The strip a newspaper runs under its flag. Every figure in it is derived rather than typed:
  # the volume counts the years the journal has been running, the number counts what it has actually
  # published — so the line keeps itself true without anyone maintaining it. No city, unlike the
  # Times' own "NEW YORK": that's a real fact about a real place, and inventing one here would be
  # inventing something about Karl
  def journal_dateline
    first = Article.published.minimum( :published_at )
    volume = first ? ( Date.current.year - first.year ) + 1 : 1
    [
      "Vol. #{ roman( volume ) }",
      "No. #{ Article.published.count }",
      l( Date.current, format: :long ),
      "Late Edition"
    ].join( " · " )
  end

  ROMAN_NUMERALS = { 1000 => "M", 900 => "CM", 500 => "D", 400 => "CD", 100 => "C", 90 => "XC",
                     50 => "L", 40 => "XL", 10 => "X", 9 => "IX", 5 => "V", 4 => "IV", 1 => "I" }.freeze

  def roman( number )
    remainder = number.to_i
    return "" if remainder < 1

    ROMAN_NUMERALS.each_with_object( +"" ) do |( value, numeral ), result|
      while remainder >= value
        result << numeral
        remainder -= value
      end
    end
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
    elsif controller_name == "messages"
      { label: "inbox", empty: false }
    elsif %w[milestones skills photo_dwells photo_dwell_events settings].include?( controller_name )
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

  # How much room a photograph's picture will take, and that it can wait until it is scrolled to — for a page of forty of
  # them, which a year of the gallery can be, nothing is fetched until it is near enough to be seen. A photograph nothing
  # is known of is simply fetched at once, since there is no telling how much room to keep for it
  def lazy_picture( photo )
    width, height = photo.web_size
    width ? { width: width, height: height, loading: "lazy" } : {}
  end

  # What a page of the gallery is called: a year, or what has no year, at its top and on its square of the map. Page zero, the featured works, is
  # called nothing to a guest — no title at its top, no lettering on its square — and the name here is the back end's, and a screen reader's
  def gallery_page_title( page )
    case page
    when YearMap::FEATURED then "the featured works"
    when YearMap::UNDATED then "sometime"
    else page
    end
  end

  # Where a page of the gallery is. Page zero is the gallery's own address; every other page asks for itself by name
  def gallery_page_path( page )
    page == YearMap::FEATURED ? see_path : see_path( year: page )
  end

  # Where a square on the map of the years leads: a year to that year's own page, a trip or an event listed by hand to its
  # album — or, an album of one photograph being no more than the photograph, to that photograph on its year's page
  def year_map_path( entry )
    return gallery_page_path( entry.year ) if entry.year_tile?
    return album_path( entry.album ) if entry.album.photos.size > 1
    see_path( year: entry.year, anchor: "album-#{ entry.album.identifier }" )
  end

  # One line of the lettering on a square of the map of the years, with the width of its text in ems — what the stylesheet sizes it by,
  # so that it runs from one side of its square to the other. The width is that of the text as it is read, not as it is written: tags
  # and entities out. Never a line in small caps, whatever it says: a browser makes them out of capitals at a share of their size that is its own — a
  # lowercase letter is 0.7 of its capital in Chromium and 0.8 in Firefox, so the width of such a line in ems cannot be known — and a word that is all
  # lowercase, in capitals fitted to the width of its square, looks as small caps would. A line of figures only — a year — is marked as one: a 5
  # and a 7 stop 0.01 em short of a capital and of the other figures, and the plate behind such a line is cut where they do, so that none of it shows over them
  def year_map_line( css_class, text )
    plain = CGI.unescapeHTML( strip_tags( text.to_s ) )
    ems = ArialBold.ems( plain )
    css_class = [ css_class, "year_map_figures" ] if plain.match?( /\A\d+\z/ )
    tag.span( text, class: css_class, style: ( "--label_ems: #{ ems }" if ems.positive? ) )
  end

  # What a button of the footer says: the page before the one being shown, the page after it or — on page zero, which has no title and no
  # place in the order of the years, and leads on to the newest — the last one, of the kind of page it is: a year's, an event's or a still's.
  # Where the last year is the current one, entire, it is this year — to: the page the button leads to
  def gallery_step_label( step, kind = :year, to: nil )
    step = :this if step == :last && kind == :year && to == Date.current.year
    "#{ step } #{ kind }"
  end

  # A button of the footer menu: a link set like the send button of the contact form — a filled squircle behind it, which squircle_fill_controller.js draws, and its label in the colour of the page's background
  def footer_button( label, path )
    tag.span( link_to( label, path, data: { controller: "blink-on-press" } ), class: "footer_button", data: { controller: "squircle-fill" } )
  end

  # Whether a page's picture on the map can be chosen at all: every page has its square there but page zero, which has one only if Karl has
  # switched it on in the settings — a picture chosen for a square nobody sees would change nothing
  def year_cover_offered?( page )
    return false if page.nil?
    page != YearMap::FEATURED || Setting.current.featured_works_visible?
  end

  # What the admin is offered under a photograph on a page of the gallery: to make it the picture that page's square on the map
  # is shown by — or, if it already is, to be told so
  def year_cover_control( page, photo, cover )
    return unless year_cover_offered?( page )
    name = gallery_page_title( page )
    if cover&.photo_id == photo.id
      tag.p( "The picture of #{ name } on the map", class: "photo_edit_link" )
    else
      button_to( "Use as the picture of #{ name } on the map", year_cover_path( year: page ), method: :patch, params: { photo_id: photo.id } )
    end
  end

  # What the admin is told at the top of a page of the gallery about the picture its square on the map is shown by, and how to
  # take the choice back if one was made
  def year_cover_note( page, cover )
    return unless year_cover_offered?( page )
    name = gallery_page_title( page )
    if cover
      safe_join( [ tag.p( "The map shows the picture of #{ name } you chose.", class: "field_hint" ), button_to( "Back to the one visitors have looked at longest", year_cover_path( year: page ), method: :delete ) ] )
    else
      tag.p( "The map shows the picture of #{ name } visitors have looked at longest. Choose another under any of the pictures below.", class: "field_hint" )
    end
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
