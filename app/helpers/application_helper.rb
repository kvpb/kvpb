module ApplicationHelper
  # the site's own words in the guest's language, for every view
  include ManualTranslation

  # The way a thing is done, of all those it may be done in (Setting::CHOICES): the one picked in the back end, or, for Karl alone, to look at it before picking it, the one the address names, "?journal_format=seven"
  def choice( name )
    asked = params[ name ] if admin?
    Setting::CHOICES.fetch( name ).include?( asked ) ? asked : Setting.current.choice( name )
  end

  # an image_tag for a photograph, its corners squircled by squircle_clip_controller.js. Its own controller is added to
  # whatever data-controller the caller gave, not put in place of it
  def photo_tag( source, options = {} )
    data = ( options[ :data ] || {} ).dup
    data[ :controller ] = [ data[ :controller ], "squircle-clip" ].compact_blank.join( " " )
    image_tag( source, options.merge( data: data ) )
  end

  # A list's badge is a picture with its words written into its address (img.shields.io/badge/-US%20English-000?…): for a translated name, the same badge with those words in it (Karl, 2026-12-22:
  # "FR French becomes Français, FR" — and nothing would have changed on screen, the words being in the picture). shields.io reads a dash or an underscore doubled, and the rest percent-encoded
  def badge_of( skill, name )
    return skill.badge_url if name == skill.name

    skill.badge_url.sub( %r{(?<=/badge/|-)#{ Regexp.escape( badge_words( skill.name ) ) }(?=-[^-/?]*(?:\?|\z))}, badge_words( name ) )
  end

  def badge_words( words )
    ERB::Util.url_encode( words.gsub( "-", "--" ).gsub( "_", "__" ) )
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
    # first = Article.published.minimum( :published_at )
    # volume = first ? ( Date.current.year - first.year ) + 1 : 1
    first = Article.published.minimum( :published_on )
    volume = first ? ( journal_today.year - first.year ) + 1 : 1
    [
      # "Vol. #{ roman( volume ) }",
      # "No. #{ Article.published.count }",
      # l( Date.current, format: :long ),
      # "Late Edition"
      manually_translate( "volume %{volume}" ) % { volume: Current.language == "ja" ? volume : roman( volume ) },
      manually_translate( "number %{number}" ) % { number: Article.published.count },
      # manually_translate_date( Date.current ),
      manually_translate_date( journal_today ),
      manually_translate( "late edition" )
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
    # when :music, :films, :code, :map then true
    when :code then Repository.none?
    # when :music, :films, :map then true
    when :map then !Place.published.exists?
    when :music, :films then true
    end
  end

  # The header's label for a page, and what it is abbreviated to when there is no room for it (Karl, 2026-12-21: "abbreviate the text [write only the first letter of each syllable]"): the first letter of each of its
  # syllables, in English — gal·ler·y GLR, jour·nal JN, mu·sic MS, in·box IB, back end BE — and in Japanese — ギャ·ラ·リー ギラリ, ジャー·ナ·ル ジナル. header_fit_controller.js writes it
  def current_section_suffix
    if controller_name == "articles"
      # { label: "journal", label_ja: "ジャーナル", empty: section_empty?( :journal ) }
      { label: "journal", abbreviation: "JN", label_ja: "ジャーナル", abbreviation_ja: "ジナル", empty: section_empty?( :journal ) }
    elsif controller_name == "albums"
      # { label: "gallery", label_ja: "ギャラリー", empty: section_empty?( :gallery ) }
      { label: "gallery", abbreviation: "GLR", label_ja: "ギャラリー", abbreviation_ja: "ギラリ", empty: section_empty?( :gallery ) }
    elsif controller_name == "pages" && action_name == "listen"
      # { label: "music", empty: section_empty?( :music ) }
      { label: "music", abbreviation: "MS", empty: section_empty?( :music ) }
    elsif controller_name == "pages" && action_name == "watch"
      # { label: "films", empty: section_empty?( :films ) }
      { label: "films", abbreviation: "F", empty: section_empty?( :films ) }
    # elsif controller_name == "pages" && action_name == "code"
    #   # { label: "code", empty: section_empty?( :code ) }
    #   { label: "code", abbreviation: "C", empty: section_empty?( :code ) }
    elsif controller_name == "repositories"
      { label: "code", abbreviation: "C", label_ja: "コード", abbreviation_ja: "コド", empty: section_empty?( :code ) }
    # elsif controller_name == "pages" && action_name == "map"
    #   # { label: "map", empty: section_empty?( :map ) }
    #   { label: "map", abbreviation: "M", empty: section_empty?( :map ) }
    elsif controller_name == "places"
      { label: "map", abbreviation: "M", label_ja: "地図", empty: section_empty?( :map ) }
    elsif controller_name == "messages"
      # { label: "inbox", empty: false }
      { label: "inbox", abbreviation: "IB", empty: false }
    # elsif %w[milestones skills photo_dwells photo_dwell_events settings].include?( controller_name )
    elsif %w[milestones skills photo_dwells photo_dwell_events settings editions gazetteers pins].include?( controller_name )
      # { label: "back end", empty: false }
      { label: "back end", abbreviation: "BE", empty: false }
    end
  end

  # the header's translation by the menu's words, before the header had its own routine (ManualTranslation#manually_translate_header; Karl, 2026-12-22), kept:
  # # the letters of a part's name for the header when there is no room for it, the first of each of its spoken syllables, in the languages whose header takes their own word. French is not one yet: "La galerie de Karl" would put his word mark last, which is his to decide
  # HEADER_ABBREVIATIONS = { "de" => { "journal" => "JN", "gallery" => "GLR", "records" => "MS", "videos" => "VDO", "code" => "C", "map" => "KT" } }.freeze
  #
  # # the header's name of the part in the guest's language (Karl, 2026-12-22: "the names of the parts of the web app aren't translated accordingly"), by the menu's own word for it, the headers that say music and films being the menu's records and videos. German writes the possessive s without an apostrophe (Duden)
  # def translated_section( section )
  #   word = { "music" => "records", "films" => "videos" }.fetch( section[ :label ], section[ :label ] )
  #   abbreviation = HEADER_ABBREVIATIONS.dig( Current.language, word )
  #   return section unless abbreviation
  #
  #   section.merge( label: manually_translate( word ), abbreviation: abbreviation, possessive: "s", language: Current.language )
  # end

  # Words a stylesheet sets in capitals, each ß of theirs marked (.eszett) for it to draw the capital, ẞ, where its uppercase would write "SS": the text itself stays spelled as it is (Karl, 2026-12-22)
  def capitalizable_eszett( words )
    safe_join( words.split( "ß", -1 ), tag.span( tag.span( "ß" ), class: "eszett" ) )
  end

  # Small capitals: the lower-case letters of a few words, each run of them in a span of its own. A font that has none, as Arial has none, leaves them to the browser, and each makes them to its own size, eight tenths of
  # the text's in Firefox and seven in Chrome: the stylesheet gives them theirs (.small_capitals)
  def small_capitals( words )
    safe_join( words.scan( /[[:lower:]]+|[^[:lower:]]+/ ).map { |run| run.match?( /[[:lower:]]/ ) ? tag.span( run, class: "small_capitals" ) : run } )
  end

  # How much of its square each kana of the header leaves white before it and after it, in thousandths of its size, as Hiragino Kaku Gothic W6 draws it. The square is the same for every kana and what is left of it is not, so
  # that kana set at one same pace are not seen to be: each is drawn back by these, and the space between two is then the one that is seen (Karl, 2026-12-23: "all kana after the last kana of my name must be spaced evenly of
  # course"). A kana that is not here yet keeps its square
  KANA_WHITE = {
    "の" => [ 75, 75 ], "ギ" => [ 83, 8 ], "コ" => [ 140, 147 ], "ジ" => [ 94, 18 ], "ド" => [ 248, 116 ], "ナ" => [ 82, 81 ], "ャ" => [ 133, 144 ], "ラ" => [ 117, 107 ], "リ" => [ 203, 206 ], "ル" => [ 39, 33 ], "ー" => [ 71, 72 ], "地" => [ 32, 32 ], "図" => [ 70, 70 ]
  }.freeze

  def kana_by_their_ink( words )
    kana = words.chars.map do |letter|
      before, after = KANA_WHITE[ letter ]
      before ? tag.span( letter, class: "kana", style: "--white_before: #{ before / 1000.0 }; --white_after: #{ after / 1000.0 }" ) : letter
    end
    safe_join( kana )
  end

  # A name written as its initials, as the header writes it when there is no room for the whole (Karl, 2026-12-21: "In the case of my name only write the initials (abbreviate each)"): each name's first letter and a full stop, so
  # "Vincent Pierre Bertin" is "V. P. B."; in the Japanese line, whose names are set apart by a ・, each one's first character and the ・ between: "ヴァンサン・ピエール・ベルタン" is "ヴ・ピ・ベ"
  def name_initials( name, japanese: false )
    if japanese
      name.split( "・" ).map { |part| part[ 0 ] }.join( "・" )
    else
      name.split.map { |part| "#{ part[ 0 ].upcase }." }.join( " " )
    end
  end

  # The forms a name gives way to, one after the other, when there is no room for it whole, as the header writes it (Karl, 2026-12-21: "Start with the second names. While the surname can be printed whole, do it. And since initials
  # don't exist in Japanese, just erase the second names first, then erase the last name"): in English, the second names — all its names but the last, the surname — as initials and the surname whole, then every name as its initial:
  # "Vincent Pierre Bertin" gives "V. P. Bertin", then "V. P. B."; in Japanese, which has no initials, the second names erased and the surname left, the line itself being erased when that has no room either:
  # "ヴァンサン・ピエール・ベルタン" gives "ベルタン". header_fit_controller.js writes them
  def name_forms( name, japanese: false )
    if japanese
      [ name.split( "・" ).last ]
    else
      words = name.split
      [ ( words[ 0...-1 ].map { |word| "#{ word[ 0 ].upcase }." } + [ words.last ] ).join( " " ), name_initials( name ) ]
    end
  end

  # Which part of the site a page is in, by the names of Setting::PARTS — nothing for a page that is in none of them: the front, the search, the back end's own pages, an error
  def current_part
    case controller_name
    when "articles" then "journal"
    when "albums", "prints", "photos", "passages" then "gallery"
    # when "pages" then { "listen" => "records", "watch" => "videos", "code" => "code", "map" => "map" }[ action_name ]
    when "repositories" then "code"
    when "places" then "map"
    # when "pages" then { "listen" => "records", "watch" => "videos", "map" => "map" }[ action_name ]
    when "pages" then { "listen" => "records", "watch" => "videos" }[ action_name ]
    end
  end

  # The switch that a part has beside the light switch, and never more than that one (Karl, 2026-12-23: "Il n'y en aura que 2, grand max, et si possible, un seul")
  SECOND_SWITCHES = { "journal" => "dyslexic", "code" => "colorblind" }.freeze

  def second_switch
    return ( "colorblind" if choice( :map_switch ) == "colorblind" && MapHelper::SIGHTS.key?( choice( :map_ground ) ) ) if current_part == "map" # the drawing has no color to mistake for another
    SECOND_SWITCHES[ current_part ]
  end

  # The parts the menu shows, in its order, each with the name section_empty? knows it by, but those the back end has it not show
  def parts_shown
    { "journal" => :journal, "gallery" => :gallery, "records" => :music, "videos" => :films, "code" => :code, "map" => :map }.reject { |part, _section| Setting.current.part_hidden?( part ) }
  end

  # Where the word mark leads: the front of the site, or, in a part that Karl has set so from the back end (Setting#wordmark_stays_in), the front of that part
  def wordmark_destination
    part = current_part
    return root_path unless part && Setting.current.wordmark_stays_in?( part )
    { "journal" => read_path, "gallery" => see_path, "records" => listen_path, "videos" => watch_path, "code" => code_path, "map" => map_path }.fetch( part )
  end

  # The front of a part of the site, by the names of Setting::PARTS: the part's own address, which the name of the part leads to in the header of its pages (Karl, 2026-12-21: "clicking the name of the part of the website
  # must bring back to the root of the part of the website") — nothing for a page of none of the parts
  def part_front( part )
    { "journal" => read_path, "gallery" => see_path, "records" => listen_path, "videos" => watch_path, "code" => code_path, "map" => map_path }[ part ]
  end

  # Whether the navigation's drawer closes by itself on a page, once its header has left the window, instead of only by hand, with Escape: as the back end has set the part the page is in (Setting#nav_closes_itself_in), the part about Karl, the front of the site, being the one that is not set, to begin with — and always on a page that is in none of the parts
  def nav_closes_itself?
    part = current_part || ( "about" if controller_name == "pages" && action_name == "gettoknowandcontact" )
    part.nil? || Setting.current.nav_closes_itself_in?( part )
  end

  # Whether the page is the front of the site, the part about Karl (pages#gettoknowandcontact), which belongs to none of the parts of Setting::PARTS: the notice of copyright does not condense the line of his name there
  # (Karl, 2026-12-21: "On this webpage also can the first line of the copyright notice be expanded.")
  def about_page?
    controller_name == "pages" && action_name == "gettoknowandcontact"
  end

  # Where MDN, the documentation of the web, explains an HTTP response status code, in the language the page is in: the status code of a real error page links there, the number itself (Karl, 2026-12-21: "On real
  # error webpages the HTTP response status code (only the number) links to its webpage on the MDN's documentation for the United States. And when the website will automatically translate itself into French
  # or German, it'll be linked to the 'fr-FR' or 'de-DE' variants accordingly."). MDN's own folders for them are en-US, fr and de (its server sends fr-FR and de-DE on to fr and de); the tags the site's languages
  # are called by, which the link says it is in (hreflang), are en-US, fr-FR and de-DE. Japanese came after (2026-12-22): MDN's folder for it is ja, its tag ja-JP
  # MDN_FOLDERS = { en: "en-US", fr: "fr", de: "de" }.freeze
  MDN_FOLDERS = { en: "en-US", fr: "fr", de: "de", ja: "ja" }.freeze
  # MDN_HREFLANGS = { en: "en-US", fr: "fr-FR", de: "de-DE" }.freeze
  MDN_HREFLANGS = { en: "en-US", fr: "fr-FR", de: "de-DE", ja: "ja-JP" }.freeze

  # def mdn_status_url( status, locale = I18n.locale )
  def mdn_status_url( status, locale = Current.language || I18n.locale )
    "https://developer.mozilla.org/#{ MDN_FOLDERS.fetch( locale.to_sym, MDN_FOLDERS[ :en ] ) }/docs/Web/HTTP/Reference/Status/#{ status.to_i }"
  end

  # def mdn_hreflang( locale = I18n.locale )
  def mdn_hreflang( locale = Current.language || I18n.locale )
    MDN_HREFLANGS.fetch( locale.to_sym, MDN_HREFLANGS[ :en ] )
  end

  # The layer a fake error page's two lines are rewritten in, a character at a time (Karl, 2026-12-21: "rewriting it one character per second"): five empty slots, which the stylesheet draws and changes one by one;
  # the real words stay beside it, only hidden, so that they are still read
  # def error_rewrite_layer
  #   tag.span( safe_join( Array.new( 5 ) { |slot| tag.span( "", class: [ "c", "c#{ slot }" ] ) } ), class: "error_rewrite", "aria-hidden": "true" )
  # end

  # as it is, the slots are given their second, one each (ErrorRewrite): at random for each page
  # def error_rewrite_layer( seconds )
  #   tag.span( safe_join( seconds.each_with_index.map { |second, slot| tag.span( "", class: [ "c", "c#{ slot }" ], style: "--at: #{ second }s" ) } ), class: "error_rewrite", "aria-hidden": "true" )
  # end

  # and, since each is rebuilt a piece at a time (Karl, 2026-12-22), the order its pieces go in, one of the stylesheet's four, drawn for each
  # def error_rewrite_layer( seconds, orders )
  #   slots = seconds.zip( orders ).each_with_index.map { |( second, order ), slot| tag.span( "", class: [ "c", "c#{ slot }" ], style: "--at: #{ second }s; --pieces: error_pieces_#{ order }" ) }
  #   tag.span( safe_join( slots ), class: "error_rewrite", "aria-hidden": "true" )
  # end

  # and the label's letters have a space of their own between them, in place of the line's justification (2026-12-22): justification put half of each space inside the next letter's box, before its glyph, so the old glyph's copy, at the box's left edge, stood that much to the left of where the letter had been, and the letter jumped as its change began. The last space closes as the last slot empties, so it is given that slot's second
  # def error_rewrite_layer( seconds, orders, spaced: false )
  #   slots = seconds.zip( orders ).each_with_index.map { |( second, order ), slot| tag.span( "", class: [ "c", "c#{ slot }" ], style: "--at: #{ second }s; --pieces: error_pieces_#{ order }" ) }
  #   if spaced
  #     gaps = Array.new( slots.size - 1 ) { |gap| gap == slots.size - 2 ? tag.span( "", class: "gap gap_last", style: "--at: #{ seconds.last }s" ) : tag.span( "", class: "gap" ) }
  #     slots = slots.zip( gaps ).flatten.compact
  #   end
  #   tag.span( safe_join( slots ), class: "error_rewrite", "aria-hidden": "true" )
  # end

  # # the second line of the easter egg: a box to each character, which says for itself what it becomes, when, and how (ErrorRewrite::Slot)
  # def error_rewrite_layer( slots )
  #   tag.span( safe_join( slots.each_with_index.map { |slot, place| tag.span( "", class: [ "c", "c#{ place }" ], style: slot.measures ) } ), class: "error_rewrite", "aria-hidden": "true" )
  # end

  # the second line of the easter egg: a box to each character, which says for itself what it becomes and when (ErrorRewrite::Slot), and holds what it goes through in between, the first three from the digits of the code
  def error_rewrite_layer( slots, digits )
    boxes = slots.each_with_index.map { |slot, place| tag.span( error_states( digits[ place ], slot.text ), class: [ "c", "c#{ place }" ], style: slot.measures ) }
    tag.span( safe_join( boxes ), class: "error_rewrite", "aria-hidden": "true" )
  end

  # What a character goes through, stroke by stroke, from the old one to the new one (Strokes): each state is a copy of the one or of the other, cut along its outline, which the stylesheet makes come in over its step and go over the next
  def error_states( old, new )
    states = { state_old: Strokes.erase( old ), state_new: Strokes.write( new ) }
    safe_join( states.flat_map { |name, cuts| cuts.map { |step, outline| tag.span( "", class: name, style: "--nth: #{ step }; --outline: #{ outline }" ) } } )
  end

  # The word above the number of a status code's page, for the eye: a box to each of its letters (StatusLabel) and, between them, spaces that share the room left over, so that it spans the number's first digit whatever the word, the window and the browser. The spaces are even as they are seen: each takes back the blanks that the letters on its two sides leave there. The word itself is beside it, to be read. On a fake page the boxes are the label's slots in the rewriting (ErrorRewrite), each with its second and what its letter goes through, and are as many as the characters of 'I am': 'コード' has one fewer, so the last is written where there was nothing, and the space before it opens
  def status_label_letters( label, rewrite = nil )
    letters = label.letters
    # letters += Array.new( [ ErrorRewrite::LABEL - letters.size, 0 ].max ) if rewrite
    letters += Array.new( [ rewrite.label.size - letters.size, 0 ].max ) if rewrite
    boxes = letters.each_with_index.flat_map do |letter, place|
      # at = "--at: #{ rewrite.label[ slot ] }s" if rewrite
      # change = [ "--ow: #{ letter&.advance || 0 }em", at, "--pieces: error_pieces_#{ rewrite.orders[ slot ] }" ] if rewrite
      # box = tag.span( "", class: [ "c", "c#{ slot }" ], style: [ "--from: '#{ letter&.glyph }'", *change ].join( "; " ) )
      slot = rewrite&.label&.at( place )
      change = [ "--ow: #{ letter&.advance || 0 }em", slot.measures ] if slot
      # box = tag.span( "", class: [ "c", "c#{ place }", { c_blank: slot&.text == " " } ], style: [ "--from: '#{ letter&.glyph }'", *change ].join( "; " ) )
      states = error_states( letter&.glyph, slot.text ) if slot
      box = tag.span( states, class: [ "c", "c#{ place }", { c_blank: slot&.text == " " } ], style: [ "--from: '#{ letter&.glyph }'", *change ].join( "; " ) )
      next [ box ] if place.zero?

      gap = letter ? tag.span( "", class: "gap", style: "--blank: #{ ( letters[ place - 1 ].after + letter.before ).round( 4 ) }" ) : tag.span( "", class: "gap gap_opening", style: "--at: #{ slot.second }s" )
      [ gap, box ]
    end
    tag.span( safe_join( boxes ), class: [ "error_letters", { error_rewrite: rewrite.present? } ], "aria-hidden": "true" )
  end

  # How many bars the pattern of announcement bars has — enough to cover a window of any size once the whole is turned through -15 degrees — and how many times a bar says what it says before it goes round: a bar must be longer than the layer is wide
  ANNOUNCEMENT_BARS = 40
  ANNOUNCEMENT_REPEATS = 8

  # Announcement bars (Karl, 2026-12-21): a pattern of bars of running text, set very large and faint behind everything, turned through -15 degrees, the direction they run in alternating from one bar to the next. A page asks for them with the announcements it has —
  # one or more, each its own words — and they are set in the layout's slot (_announcement_bars.html.erb, announcement_bars.css). Never in the gallery, which is not to distract its guest: nothing is asked for there, and nothing sent to the slot, whoever asks. Nothing, for no announcement
  def announcement_bars( *announcements )
    texts = announcements.flatten.map { |announcement| announcement.to_s.strip }.compact_blank
    return if texts.empty? || current_part == "gallery"

    content_for :announcements, render( "application/announcement_bars", texts: texts )
    nil
  end

  # What runs behind a part that the back end has set so (Setting#announcements_in): Karl's names, as behind the front page, or the part's own, in every language of the site
  ANNOUNCEMENT_NAMES = [ "Karl Vincent Pierre Bertin", "カール・ヴァンサン・ピエール・ベルタン", "Karl Thomas George West", "カール・トーマス・ジョージ・ウェスト" ].freeze
  # What follows each of the names behind a part, in the writing the name is in (Karl, 2026-12-26: "But append 'worldwide' to my name in Latin, '世界中で' in Japanese.", "In background announcement text only."): the map alone has it. The Japanese is written with ideograms, which the file of the kana that visitors are sent doesn't have: for as long as they aren't sent those (ideograms_served?), the Latin word follows every name (Karl: "So if the current CJK font is missing these, just print 'worldwide'.")
  ANNOUNCEMENT_ENDINGS = { "map" => { latin: " worldwide", japanese: "世界中で" } }.freeze

  def part_announcements
    part = current_part
    return [] unless part && Setting.current.announcements_in?( part )
    # choice( :announcements ) == "part" ? [ part, *ManualTranslation::WORDS.fetch( part, {} ).values ].uniq( &:downcase ) : ANNOUNCEMENT_NAMES
    return [ part, *ManualTranslation::WORDS.fetch( part, {} ).values ].uniq( &:downcase ) if choice( :announcements ) == "part"

    endings = ANNOUNCEMENT_ENDINGS.fetch( part, {} )
    ANNOUNCEMENT_NAMES.map { |name| "#{ name }#{ endings[ name.match?( ANNOUNCEMENT_FULL_WIDTH ) && ideograms_served? ? :japanese : :latin ] }" }
  end

  # Whether the site has the file of the bars' typeface with the ideograms they may say (announcement_bars.css), which the repository doesn't
  def ideograms_served?
    Rails.public_path.join( "fonts/hiragino-sans-w9-ideograms.woff" ).exist?
  end

  # What the letters of an announcement are taken to measure across, in ems, set in the bars' type (Arial in capitals, the kana and the ideograms of Hiragino Kaku Gothic Pro): a full-width character a whole em, a space a third of one, any other letter three-quarters of one — what the capitals of Arial Black come to on average over a name, within 5% either way on the two of his (measured 2026-12-21). It is for a pace, which an estimate serves: the loop's distance is half of the track, whatever it measures (announcement_bars.css)
  ANNOUNCEMENT_FULL_WIDTH = /[\u3000-\u30FF\u3400-\u4DBF\u4E00-\u9FFF\uFF00-\uFFEF]/
  # Arial Black's capitals are wider than Arial Bold's, and its space too (Karl, 2026-12-21: "For this text only use Arial Black."): measured in the bars, 'Karl Vincent Pierre Bertin' is 17.4 ems and 'Karl Thomas George West' 16.8, the space 0.333 em and the kana of Hiragino Sans W9 a whole em each, which makes 0.75 em for a letter on average, within 5% either way, where it had been two-thirds for Arial Bold
  # ANNOUNCEMENT_SPACE_EM = 0.28
  # ANNOUNCEMENT_LETTER_EM = 0.67
  ANNOUNCEMENT_SPACE_EM = 0.33
  ANNOUNCEMENT_LETTER_EM = 0.75

  def announcement_text_em( text )
    text.to_s.each_char.sum do |character|
      case character
      when ANNOUNCEMENT_FULL_WIDTH then 1.0
      when " " then ANNOUNCEMENT_SPACE_EM
      else ANNOUNCEMENT_LETTER_EM
      end
    end
  end

  # How long, in ems, a bar's run is: what it says ANNOUNCEMENT_REPEATS times over, in the order the bar was given, each with the em of room after it that the stylesheet leaves; the bars go at one pace in ems a second, so that this is what a run's time is worked out from (_announcement_bars.html.erb, announcement_bars.css)
  def announcement_run_em( words )
    ANNOUNCEMENT_REPEATS.times.sum { |turn| announcement_text_em( words[ turn % words.size ] ) + 1 }
  end

  # Where a bar begins, behind a part whose names are followed by a word: with every bar beginning at the beginning of a name, as behind the front page, and at their pace, 'worldwide' would first come into the window after a minute or two, on six bars at once, and '世界中で' after seven. Each bar begins that much further along, then, a share of the length of one of the things it says,
  # two-thirds or so of it more than the bar before: the shares, looked for over the windows from 320 to 2560 pixels wide, for which both words are in every one of them from the start, and beside the map as much as they can be
  ANNOUNCEMENT_STEP = 0.66
  ANNOUNCEMENT_FIRST = 0.35

  def announcement_start_em( words, bar )
    announcement_run_em( words ) / ANNOUNCEMENT_REPEATS * ( ( bar * ANNOUNCEMENT_STEP + ANNOUNCEMENT_FIRST ) % 1 )
  end

  # How far along each of the bars begins, in ems, from the first to the last: at the beginning of a name, but behind a part whose names are followed by a word
  def announcement_starts( texts )
    Array.new( ANNOUNCEMENT_BARS ) { |bar| ANNOUNCEMENT_ENDINGS.key?( current_part ) ? announcement_start_em( texts.rotate( bar ), bar ).round( 1 ) : 0 }
  end

  # What the stylesheet had to know of a bar, in the straight version (_announcement_bars.html.erb)
  # def announcement_measures( words, bar )
  #   measures = [ "--announcement_run: #{ announcement_run_em( words ).round( 1 ) }" ]
  #   measures << "--announcement_start: #{ announcement_start_em( words, bar ).round( 1 ) }" if ANNOUNCEMENT_ENDINGS.key?( current_part )
  #   measures.join( "; " )
  # end

  # The types of navigation, named as the body's class is — navigation_<type> — and as the stylesheet and the script that make each are (Karl, 2026-12-21):
  #   "contents-first"  navigation_contents-first: the navigation floats over the page and keeps no room of its own; its labels, rotated through -45 degrees, come in and go out the window along a -45-degree line, set on solid grounds while the navigation is visible;
  #                     hidden, it leaves the wordmark, scaled down with the header, and the light switch, on the blur
  #   "drawer"          navigation_drawer: the drawer as it has been built, a column beside the page that closes towards the window's left border once the header has gone
  #   "original"        navigation_original: the navigation as it was before the drawer, a column that stays, with no controller of its own; the error pages' (their own layout) is of this one, and the map's, which must be shown at all times
  #   "none"            navigation_none: no navigation at all (Karl, 2026-12-21: "Just remove the general navigation from the gallery."): no links, no drawer, nothing to open or to close; the word mark is the header's alone, then, and the light switch and the notice of copyright the footer's, as they are the navigation's in any other part; the page has the whole window, and, when the window is too short for them, the masthead and the footer are scaled down together and the notice is erased
  #   "site-map"        navigation_site-map: not one of these by part but another type nonetheless — the map of the years, "just another navigation in the end" (Karl, 2026-12-21), which only the gallery has, and its views set
  #   "bar"             navigation_bar: the same as "none", with the parts of the site in one line under the header, for a part one may want to leave for another (Karl, 2026-12-23: "la navigation globale, j'aimerais qu'elle apparaisse quand même dans le journal")
  # Which type each part of the site has is worked out part by part: this is the table, the part about Karl being "about"
  NAVIGATION_TYPES = {
    "about" => "drawer",
    # "journal" => "drawer",   (until it had a navigation of its own, 2026-12-25)
    "journal" => "bar",
    # "gallery" => "contents-first",   (until the evening of 2026-12-21, when Karl said "this type of menu doesn't fit the gallery. I mean, I like this third version of the original navigation with the labels on a slope and everything. It just doesn't fit this part of the website")
    # "gallery" => "drawer",   (until the evening of 2026-12-21, when Karl said "Just remove the general navigation from the gallery.")
    "gallery" => "none",
    "records" => "drawer",
    "videos" => "drawer",
    "code" => "drawer",
    # "map" => "drawer"   (until the evening of 2026-12-25, when Karl said "The NAV of the map isn't a drawer-style navigation, it must remain shown at all times.")
    "map" => "original"
  }.freeze

  # the type of a page that is in none of the parts: the front of the site's search, the back end's own pages
  NAVIGATION_TYPE_OF_NO_PART = "drawer"

  # The type of navigation a page is given, by the part of the site it is in — see NAVIGATION_TYPES
  def navigation_type
    part = current_part || ( "about" if controller_name == "pages" && action_name == "gettoknowandcontact" )
    NAVIGATION_TYPES.fetch( part, NAVIGATION_TYPE_OF_NO_PART )
  end

  # How much room a photograph's picture will take, and that it can wait until it is scrolled to — for a page of forty of
  # them, which a year of the gallery can be, nothing is fetched until it is near enough to be seen. A photograph nothing
  # is known of is simply fetched at once, since there is no telling how much room to keep for it
  def lazy_picture( photo )
    width, height = photo.web_size
    width ? { width: width, height: height, loading: "lazy" } : {}
  end

  # The pictures of a Cover Flow, in the order of the podium, under the names style.css knows them by
  COVER_FLOW_PLACES = %w[ middle left right far_left far_right ].freeze

  # How wide each picture of a Cover Flow is for its height, for its stage to hand to style.css, which works out from that
  # alone how big each is and where it stands, before any of them has arrived. 0 is a place nobody stands at, and a
  # photograph nothing is known of is taken for a square
  def cover_flow_proportions( photos )
    COVER_FLOW_PLACES.each_with_index.map do |place, index|
      photo = photos[ index ]
      width, height = photo&.web_size
      proportion = width ? ( width.to_f / height ).round( 4 ) : ( photo ? 1 : 0 )
      "--#{ place }: #{ proportion }"
    end.join( "; " )
  end

  # What a page of the gallery is called: a year, or what has no year, at its top and on its square of the map. Page zero, the featured works, is
  # called nothing to a guest — no title at its top, no lettering on its square — and the name here is the back end's, and a screen reader's
  def gallery_page_title( page )
    case page
    when YearMap::FEATURED then "the featured works"
    when YearMap::SOMETIME then "sometime"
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
  # def year_map_line( css_class, text )
  def year_map_line( css_class, text, lang: nil )
    # strip_tags writes a non-breaking space as &nbsp;, which CGI does not read back: counted as six characters, it left a German or French span of days narrower than its square (2026-12-22)
    # plain = CGI.unescapeHTML( strip_tags( text.to_s ) )
    plain = CGI.unescapeHTML( strip_tags( text.to_s ).gsub( "&nbsp;", " " ) )
    ems = ArialBold.ems( plain )
    css_class = [ css_class, "year_map_figures" ] if plain.match?( /\A\d+\z/ )
    # tag.span( text, class: css_class, style: ( "--label_ems: #{ ems }" if ems.positive? ) )
    tag.span( text, class: css_class, style: ( "--label_ems: #{ ems }" if ems.positive? ), lang: lang )
  end

  # What a button of the footer says: the page before the one being shown, the page after it or — on page zero, which has no title and no
  # place in the order of the years, and leads on to the newest — the last one, of the kind of page it is: a year's, an event's or a still's.
  # Where the last year is the current one, entire, it is this year — to: the page the button leads to
  def gallery_step_label( step, kind = :year, to: nil )
    step = :this if step == :last && kind == :year && to == Date.current.year
    "#{ step } #{ kind }"
  end

  # A button of the footer menu: a link set like the send button of the contact form — a filled squircle behind it, which squircle_fill_controller.js draws, and its label in the colour of the page's background,
  # given in English and written in the guest's language (Karl, 2026-12-25: "also translate the buttons.")
  def footer_button( label, path )
    # tag.span( link_to( label, path, data: { controller: "blink-on-press" } ), class: "footer_button", data: { controller: "squircle-fill" } )
    tag.span( link_to( manually_translate( label ), path, lang: language_of( label ), data: { controller: "blink-on-press" } ), class: "footer_button", data: { controller: "squircle-fill" } )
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
