require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "photo_tag hands a photograph to the squircle controller" do
    assert_includes photo_tag( "/photo.jpg", class: "album_photo" ), 'data-controller="squircle-clip"'
  end

  test "photo_tag adds to the controllers a photograph already has, and doesn't replace them" do
    html = photo_tag( "/photo.jpg", data: { controller: "dwell-tracker", dwell_tracker_photo_id_value: 3 } )

    assert_includes html, 'data-controller="dwell-tracker squircle-clip"'
    assert_includes html, 'data-dwell-tracker-photo-id-value="3"'
  end

  test "photo_tag keeps the other options of the image" do
    html = photo_tag( "/photo.jpg", class: "album_photo", draggable: false, data: { squircle_clip_radius_value: 10 } )

    assert_includes html, 'class="album_photo"'
    assert_includes html, 'draggable="false"'
    assert_includes html, 'data-squircle-clip-radius-value="10"'
  end

  test "lazy_picture holds a picture back, and keeps the room it will take, once that is known" do
    photo = Photo.new
    photo.define_singleton_method( :web_size ) { [ 3200, 2133 ] }

    assert_equal( { width: 3200, height: 2133, loading: "lazy" }, lazy_picture( photo ) )
  end

  test "lazy_picture asks for nothing when nothing is known of the picture, which is then simply fetched at once" do
    assert_equal( {}, lazy_picture( Photo.new ) )
  end

  test "a Cover Flow's stage is told how wide each of its pictures is for its height, in the order of the podium, 0 where nobody stands and a square where nothing is known" do
    photos = [ [ 3200, 2560 ], [ 2133, 3200 ], nil ].map { |size| Photo.new.tap { |photo| photo.define_singleton_method( :web_size ) { size } } }

    assert_equal "--middle: 1.25; --left: 0.6666; --right: 1; --far_left: 0; --far_right: 0", cover_flow_proportions( photos )
  end

  test "a page of the gallery is called by its year, or sometime, or — to the back end and a screen reader alone — the featured works" do
    assert_equal "the featured works", gallery_page_title( :featured )
    assert_equal "sometime", gallery_page_title( YearMap::SOMETIME )
    assert_equal 2024, gallery_page_title( 2024 )
  end

  test "page zero is the gallery's own address, and every other page asks for itself by name" do
    assert_equal see_path, gallery_page_path( :featured )
    assert_equal "/gallery?year=2024", gallery_page_path( 2024 )
    assert_equal "/gallery?year=OUTATIME", gallery_page_path( YearMap::SOMETIME )
  end

  test "a square of the map leads to its year's page, to its album's own page, or to its single photograph on its year's page" do
    trip = Album.create!( title: "Trip", map_listed: true )
    2.times { |i| trip.photos.create!( position: i + 1 ) }
    shot = Album.create!( title: "Shot", map_listed: true )
    shot.photos.create!( position: 1 )

    assert_equal "/gallery?year=2024", year_map_path( YearMap::Entry.new( year: 2024 ) )
    assert_equal "/gallery?year=OUTATIME", year_map_path( YearMap::Entry.new( year: YearMap::SOMETIME ) )
    assert_equal album_path( trip ), year_map_path( YearMap::Entry.new( year: 2024, album: trip ) )
    assert_equal "/gallery?year=2024#album-shot", year_map_path( YearMap::Entry.new( year: 2024, album: shot ) )
  end

  test "year_map_line sizes a line by the width of its text as it is read, not as it is written" do
    line = year_map_line( "year_map_title", "<b>Rock</b> &amp; roll".html_safe )

    assert_includes line, 'class="year_map_title"'
    assert_includes line, "--label_ems: #{ ArialBold.ems( "Rock & roll" ) }"
  end

  test "year_map_line measures a non-breaking space as a space, and marks the line's language" do
    spaced = year_map_line( "year_map_date", "au 28" )
    broken = year_map_line( "year_map_date", "au\u00A028", lang: "fr" )

    assert_equal spaced[ /--label_ems: [\d.]+/ ], broken[ /--label_ems: [\d.]+/ ]
    assert_includes broken, 'lang="fr"'
    assert_not_includes spaced, "lang="
  end

  test "year_map_line escapes what is not safe, and says nothing of the width of nothing" do
    assert_includes year_map_line( "year_map_date", "<i>" ), "&lt;i&gt;"
    assert_no_match( /style/, year_map_line( "year_map_date", "" ) )
    assert_includes year_map_line( "year_map_year", 2024 ), 'style="--label_ems: 2.224"'
  end

  test "year_map_line measures what is read, in capitals, and never sets a line in small caps, which two browsers size differently" do
    line = year_map_line( "year_map_year", "sometime" )

    assert_includes line, "--label_ems: #{ ArialBold.ems( "sometime" ) }"
    assert_includes line, 'class="year_map_year"'
    assert_not_includes line, "small"
  end

  test "year_map_line marks a line of figures only, whose plate is cut at the height of a 5 and a 7, and no other line" do
    assert_includes year_map_line( "year_map_year", 2024 ), 'class="year_map_year year_map_figures"'
    assert_includes year_map_line( "year_map_date", "2024" ), 'class="year_map_date year_map_figures"'
    assert_no_match( /year_map_figures/, year_map_line( "year_map_year", "sometime" ) )
    assert_no_match( /year_map_figures/, year_map_line( "year_map_date", "from July 1, 2024 to July 9, 2024" ) )
    assert_no_match( /year_map_figures/, year_map_line( "year_map_title", "Route 66" ) )
  end

  test "gallery_step_label names the page before, the page after and, on page zero, the last one by the kind of page they are" do
    assert_equal "previous year", gallery_step_label( :previous )
    assert_equal "next year", gallery_step_label( :next, :year )
    assert_equal "previous event", gallery_step_label( :previous, :event )
    assert_equal "next still", gallery_step_label( :next, :still )
    assert_equal "last year", gallery_step_label( :last )
    assert_equal "last event", gallery_step_label( :last, :event )
    assert_equal "last still", gallery_step_label( :last, :still )
  end

  test "a button of the gallery is written in the guest's language and marked so, the French next and previous without their noun and this year whole" do
    written = {
      "en" => [ "next year", "previous year", "last year", "this year" ],
      "fr" => [ "suivante", "précédente", "dernière année", "cette année" ],
      "de" => [ "nächstes Jahr", "vorheriges Jahr", "letztes Jahr", "dieses Jahr" ],
      "ja" => [ "翌年", "前年", "最新の年", "今年" ]
    }
    written.each do |language, words|
      Current.language = language
      labels = [ gallery_step_label( :next ), gallery_step_label( :previous ), gallery_step_label( :last ), gallery_step_label( :last, :year, to: Date.current.year ) ]

      labels.zip( words ).each do |label, word|
        link = Nokogiri::HTML5.fragment( footer_button( label, "/gallery" ) ).at_css( ".footer_button > a" )
        assert_equal word, link.text
        language == "en" ? assert_nil( link[ "lang" ] ) : assert_equal( language, link[ "lang" ] )
      end
    end
  ensure
    Current.language = nil
  end

  test "gallery_step_label says this year of the current year, entire, and last year of any other, and only on page zero's own button" do
    assert_equal "this year", gallery_step_label( :last, :year, to: Date.current.year )
    assert_equal "last year", gallery_step_label( :last, :year, to: Date.current.year - 1 )
    assert_equal "last year", gallery_step_label( :last, :year, to: 2019 )
    assert_equal "last year", gallery_step_label( :last, :year, to: YearMap::SOMETIME )
    assert_equal "last event", gallery_step_label( :last, :event, to: Date.current.year )
    assert_equal "previous year", gallery_step_label( :previous, :year, to: Date.current.year )
    assert_equal "next year", gallery_step_label( :next, :year, to: Date.current.year )
  end

  test "footer_button is a link inside a squircle-filled wrapper, set like the send button of the contact form" do
    assert_dom_equal(
      '<span class="footer_button" data-controller="squircle-fill"><a data-controller="blink-on-press" href="/gallery?year=2023">previous year</a></span>',
      footer_button( "previous year", "/gallery?year=2023" )
    )
  end

  test "current_part names the part of the site a page is in, and nothing for a page that is in none of them" do
    {
      [ "articles", "index" ] => "journal",
      [ "albums", "index" ] => "gallery", [ "albums", "show" ] => "gallery", [ "prints", "show" ] => "gallery", [ "photos", "edit" ] => "gallery", [ "passages", "new" ] => "gallery",
      # [ "pages", "listen" ] => "records", [ "pages", "watch" ] => "videos", [ "pages", "code" ] => "code", [ "pages", "map" ] => "map",
      [ "pages", "listen" ] => "records", [ "pages", "watch" ] => "videos", [ "repositories", "index" ] => "code", [ "places", "index" ] => "map",
      [ "pages", "gettoknowandcontact" ] => nil, [ "pages", "search" ] => nil, [ "settings", "edit" ] => nil, [ "messages", "index" ] => nil, [ "errors", "show" ] => nil
    }.each do |( controller_value, action_value ), part|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      if part
        assert_equal part, current_part, "#{ controller_value }##{ action_value }"
      else
        assert_nil current_part, "#{ controller_value }##{ action_value }"
      end
    end
  end

  test "wordmark_destination leads to the front of the site, except in a part the back end has set so, and every part that can be set has a front of its own" do
    pages = {
      "journal" => [ "articles", "index", read_path ], "gallery" => [ "albums", "index", see_path ], "records" => [ "pages", "listen", listen_path ],
      # "videos" => [ "pages", "watch", watch_path ], "code" => [ "pages", "code", code_path ], "map" => [ "pages", "map", map_path ]
      "videos" => [ "pages", "watch", watch_path ], "code" => [ "repositories", "index", code_path ], "map" => [ "places", "index", map_path ]
    }
    assert_equal Setting::PARTS.sort, pages.keys.sort

    pages.each do |part, ( controller_value, action_value, front )|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      Setting.current.update!( wordmark_stays_in: [] )
      assert_equal root_path, wordmark_destination, "#{ part }, not set"
      Setting.current.update!( wordmark_stays_in: [ part ] )
      assert_equal front, wordmark_destination, "#{ part }, set"
      Setting.current.update!( wordmark_stays_in: Setting::PARTS - [ part ] )
      assert_equal root_path, wordmark_destination, "#{ part }, every other part set"
    end
  end

  test "the front of the site, and a page of no part, lead the word mark to the front of the site, whatever is set" do
    Setting.current.update!( wordmark_stays_in: Setting::PARTS )
    define_singleton_method( :controller_name ) { "pages" }
    define_singleton_method( :action_name ) { "gettoknowandcontact" }

    assert_equal root_path, wordmark_destination
  end

  test "nav_closes_itself? is as the back end has set the part a page is in, the part about Karl being the one that is not set to begin with" do
    pages = {
      "about" => [ "pages", "gettoknowandcontact" ], "journal" => [ "articles", "index" ], "gallery" => [ "albums", "index" ], "records" => [ "pages", "listen" ],
      # "videos" => [ "pages", "watch" ], "code" => [ "pages", "code" ], "map" => [ "pages", "map" ]
      "videos" => [ "pages", "watch" ], "code" => [ "repositories", "index" ], "map" => [ "places", "index" ]
    }
    assert_equal Setting::NAV_PARTS.sort, pages.keys.sort

    pages.each do |part, ( controller_value, action_value )|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      Setting.current.update!( nav_closes_itself_in: Setting::PARTS )
      assert_equal part != "about", nav_closes_itself?, "#{ part }, as it begins"
      Setting.current.update!( nav_closes_itself_in: [] )
      assert_not nav_closes_itself?, "#{ part }, none set"
      Setting.current.update!( nav_closes_itself_in: [ part ] )
      assert nav_closes_itself?, "#{ part }, set"
      Setting.current.update!( nav_closes_itself_in: Setting::NAV_PARTS - [ part ] )
      assert_not nav_closes_itself?, "#{ part }, every other part set"
    end
  end

  test "a page of none of the parts closes the navigation by itself, whatever is set" do
    Setting.current.update!( nav_closes_itself_in: [] )

    [ [ "pages", "search" ], [ "settings", "edit" ], [ "errors", "show" ] ].each do |controller_value, action_value|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      assert nav_closes_itself?, "#{ controller_value }##{ action_value }"
    end
  end

  # test "navigation_type is the type the table gives the part a page is in: contents-first for the gallery, the drawer's for every other part" do
  #   ... (the gallery had the sloped labels from the morning of 2026-12-21 to its evening, when Karl said they did not fit it: the test as it was is the one below, with the gallery's line)
  #   test "navigation_type is the type the table gives the part a page is in: the drawer's for every part, the gallery's sloped labels, navigation_contents-first, having been taken from it" do
  #     pages = {
  #       "about" => [ "pages", "gettoknowandcontact" ], "journal" => [ "articles", "index" ], "gallery" => [ "albums", "index" ], "records" => [ "pages", "listen" ],
  #       "videos" => [ "pages", "watch" ], "code" => [ "pages", "code" ], "map" => [ "pages", "map" ]
  #     }
  #     assert_equal Setting::NAV_PARTS.sort, ApplicationHelper::NAVIGATION_TYPES.keys.sort
  #     assert_empty ApplicationHelper::NAVIGATION_TYPES.values - %w[ contents-first drawer original ]
  #
  #     pages.each do |part, ( controller_value, action_value )|
  #       define_singleton_method( :controller_name ) { controller_value }
  #       define_singleton_method( :action_name ) { action_value }
  #
  #       assert_equal ApplicationHelper::NAVIGATION_TYPES.fetch( part ), navigation_type, part
  #     end
  #     assert_equal [ "drawer" ], ApplicationHelper::NAVIGATION_TYPES.values.uniq
  #   end

  test "navigation_type is the type the table gives the part a page is in: the drawer's for every part, the gallery's none, no navigation at all, having been taken from it" do
    pages = {
      "about" => [ "pages", "gettoknowandcontact" ], "journal" => [ "articles", "index" ], "gallery" => [ "albums", "index" ], "records" => [ "pages", "listen" ],
      # "videos" => [ "pages", "watch" ], "code" => [ "pages", "code" ], "map" => [ "pages", "map" ]
      "videos" => [ "pages", "watch" ], "code" => [ "repositories", "index" ], "map" => [ "places", "index" ]
    }
    assert_equal Setting::NAV_PARTS.sort, ApplicationHelper::NAVIGATION_TYPES.keys.sort
    # assert_empty ApplicationHelper::NAVIGATION_TYPES.values - %w[ contents-first drawer none original ]
    assert_empty ApplicationHelper::NAVIGATION_TYPES.values - %w[ bar contents-first drawer none original ]

    pages.each do |part, ( controller_value, action_value )|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      assert_equal ApplicationHelper::NAVIGATION_TYPES.fetch( part ), navigation_type, part
    end
    assert_equal "none", ApplicationHelper::NAVIGATION_TYPES.fetch( "gallery" )
    # assert_equal [ "drawer" ], ApplicationHelper::NAVIGATION_TYPES.except( "gallery" ).values.uniq
    # the journal has a bar of its own since 2026-12-25
    assert_equal "bar", ApplicationHelper::NAVIGATION_TYPES.fetch( "journal" )
    # assert_equal [ "drawer" ], ApplicationHelper::NAVIGATION_TYPES.except( "gallery", "journal" ).values.uniq
    # and the map one that stays, since that evening
    assert_equal "original", ApplicationHelper::NAVIGATION_TYPES.fetch( "map" )
    assert_equal [ "drawer" ], ApplicationHelper::NAVIGATION_TYPES.except( "gallery", "journal", "map" ).values.uniq
  end

  test "capitalizable_eszett leaves each ß in the words and marks it, for the stylesheet to draw its capital" do
    assert_equal 'Wie hei<span class="eszett"><span>ß</span></span>en Sie?', capitalizable_eszett( "Wie heißen Sie?" )
    assert_equal "Name", capitalizable_eszett( "Name" )
  end

  test "name_initials writes each name of a name as its first letter and a full stop, and, in Japanese, each of the names a ・ sets apart as its first character" do
    assert_equal "V. P. B.", name_initials( "Vincent Pierre Bertin" )
    assert_equal "T. G. W.", name_initials( "Thomas George West" )
    # assert_equal "ビ・ピ・ベ", name_initials( "ビンセント・ピエール・ベルティン", japanese: true )
    assert_equal "ヴ・ピ・ベ", name_initials( "ヴァンサン・ピエール・ベルタン", japanese: true )
    assert_equal "ト・ジ・ウ", name_initials( "トーマス・ジョージ・ウェスト", japanese: true )
  end

  test "name_forms gives the forms a name gives way to: the second names as initials with the surname whole, then every name as its initial, and, in Japanese, which has no initials, the surname alone" do
    assert_equal [ "V. P. Bertin", "V. P. B." ], name_forms( "Vincent Pierre Bertin" )
    assert_equal [ "T. G. West", "T. G. W." ], name_forms( "Thomas George West" )
    # assert_equal [ "ベルティン" ], name_forms( "ビンセント・ピエール・ベルティン", japanese: true )
    assert_equal [ "ベルタン" ], name_forms( "ヴァンサン・ピエール・ベルタン", japanese: true )
    assert_equal [ "ウェスト" ], name_forms( "トーマス・ジョージ・ウェスト", japanese: true )
  end

  test "behind the map, the Japanese names are followed by the Japanese word, or by the Latin one for as long as visitors aren't sent the typeface that has its ideograms" do
    define_singleton_method( :current_part ) { "map" }
    define_singleton_method( :admin? ) { false }
    define_singleton_method( :ideograms_served? ) { true }
    assert_equal [ "Karl Vincent Pierre Bertin worldwide", "カール・ヴァンサン・ピエール・ベルタン世界中で", "Karl Thomas George West worldwide", "カール・トーマス・ジョージ・ウェスト世界中で" ], part_announcements

    define_singleton_method( :ideograms_served? ) { false }
    assert_equal [ "Karl Vincent Pierre Bertin worldwide", "カール・ヴァンサン・ピエール・ベルタン worldwide", "Karl Thomas George West worldwide", "カール・トーマス・ジョージ・ウェスト worldwide" ], part_announcements
  end

  test "every part's label has the abbreviation the header writes when there is no room for it: the first letter of each of its syllables, in English and in Japanese where it has one" do
    {
      [ "articles", "index" ] => [ "journal", "JN", "ジナル" ], [ "albums", "index" ] => [ "gallery", "GLR", "ギラリ" ], [ "pages", "listen" ] => [ "music", "MS", nil ],
      # [ "pages", "watch" ] => [ "films", "F", nil ], [ "pages", "code" ] => [ "code", "C", nil ], [ "pages", "map" ] => [ "map", "M", nil ]
      [ "pages", "watch" ] => [ "films", "F", nil ], [ "repositories", "index" ] => [ "code", "C", "コド" ], [ "places", "index" ] => [ "map", "M", nil ],
      [ "editions", "index" ] => [ "back end", "BE", nil ], [ "gazetteers", "index" ] => [ "back end", "BE", nil ], [ "pins", "edit" ] => [ "back end", "BE", nil ]
    }.each do |( controller_value, action_value ), ( label, abbreviation, abbreviation_ja )|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      section = current_section_suffix
      assert_equal label, section[ :label ]
      assert_equal abbreviation, section[ :abbreviation ], label
      abbreviation_ja ? ( assert_equal abbreviation_ja, section[ :abbreviation_ja ], label ) : ( assert_nil section[ :abbreviation_ja ], label )
    end
  end

  test "announcement_bars sends the announcements it is given to the layout's slot, the blank ones left out" do
    define_singleton_method( :controller_name ) { "pages" }
    define_singleton_method( :action_name ) { "gettoknowandcontact" }

    announcement_bars( "announcement", " ", nil, [ "annonce" ] )

    slot = content_for( :announcements )
    # assert_includes slot, 'id="announcement_bars"'
    # assert_includes slot, '<span class="announcement_text">announcement</span>'
    # assert_includes slot, '<span class="announcement_text">annonce</span>'
    # assert_equal ApplicationHelper::ANNOUNCEMENT_BARS, slot.scan( 'class="announcement_bar"' ).size
    assert_includes slot, 'id="announcement_lines"'
    assert_includes slot, %(data-announcement-bars-texts-value="#{ ERB::Util.html_escape( %w[ announcement annonce ].to_json ) }")
  end

  test "announcement_bars sends nothing for no announcement" do
    define_singleton_method( :controller_name ) { "pages" }
    define_singleton_method( :action_name ) { "gettoknowandcontact" }

    announcement_bars
    announcement_bars( " ", nil, [] )

    assert_nil content_for( :announcements )
  end

  test "announcement_bars sends nothing in the gallery, in any page of it, whoever asks" do
    [ "albums", "photos", "passages", "prints" ].each do |gallery|
      define_singleton_method( :controller_name ) { gallery }

      announcement_bars( "announcement" )

      assert_nil content_for( :announcements ), gallery
    end
  end

  test "announcement_text_em takes a full-width character for a whole em, a space for its share of one and any other letter for its" do
    assert_in_delta 3.0, announcement_text_em( "カール" ), 0.001
    assert_in_delta 5.0, announcement_text_em( "カール・ヴァンサン".first( 5 ) ), 0.001
    assert_in_delta ApplicationHelper::ANNOUNCEMENT_SPACE_EM, announcement_text_em( " " ), 0.001
    assert_in_delta ApplicationHelper::ANNOUNCEMENT_LETTER_EM, announcement_text_em( "K" ), 0.001
    assert_in_delta ( 4 * ApplicationHelper::ANNOUNCEMENT_LETTER_EM ) + ApplicationHelper::ANNOUNCEMENT_SPACE_EM + 3.0, announcement_text_em( "Karl カール" ), 0.001
    assert_in_delta 0.0, announcement_text_em( nil ), 0.001
  end

  test "announcement_run_em is what a bar says over its repeats, in order, each with an em of room after it" do
    assert_in_delta ApplicationHelper::ANNOUNCEMENT_REPEATS * ( 3.0 + 1 ), announcement_run_em( [ "カール" ] ), 0.001
    assert_in_delta ( 4 * ( 3.0 + 1 ) ) + ( 4 * ( ( 3 * ApplicationHelper::ANNOUNCEMENT_LETTER_EM ) + 1 ) ), announcement_run_em( [ "カール", "ABC" ] ), 0.001
  end

  # test "mdn_status_url is MDN's page for an HTTP status in the language of the site: en-US, and fr and de, its folders for the others, en-US for any other" do
  test "mdn_status_url is MDN's page for an HTTP status in the language of the site: en-US, and fr, de and ja, its folders for the others, en-US for any other" do
    assert_equal "https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/404", mdn_status_url( 404 )
    assert_equal "https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/500", mdn_status_url( "500", :en )
    assert_equal "https://developer.mozilla.org/fr/docs/Web/HTTP/Reference/Status/422", mdn_status_url( 422, :fr )
    assert_equal "https://developer.mozilla.org/de/docs/Web/HTTP/Reference/Status/406", mdn_status_url( 406, "de" )
    # assert_equal "https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/400", mdn_status_url( 400, :ja )
    # Japanese has its folder now; Spanish is the other language
    assert_equal "https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Status/400", mdn_status_url( 400, :ja )
    assert_equal "https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/400", mdn_status_url( 400, :es )
  end

  # test "mdn_hreflang is the tag the site's language is called by: en-US, fr-FR, de-DE" do
  test "mdn_hreflang is the tag the site's language is called by: en-US, fr-FR, de-DE, ja-JP" do
    assert_equal "en-US", mdn_hreflang
    assert_equal "fr-FR", mdn_hreflang( :fr )
    assert_equal "de-DE", mdn_hreflang( :de )
    # assert_equal "en-US", mdn_hreflang( :ja )
    assert_equal "ja-JP", mdn_hreflang( :ja )
    assert_equal "en-US", mdn_hreflang( :es )
  end

  test "about_page? is true for the front of the site only, the part about Karl" do
    define_singleton_method( :controller_name ) { "pages" }
    define_singleton_method( :action_name ) { "gettoknowandcontact" }
    assert about_page?

    define_singleton_method( :action_name ) { "listen" }
    assert_not about_page?

    define_singleton_method( :controller_name ) { "articles" }
    define_singleton_method( :action_name ) { "gettoknowandcontact" }
    assert_not about_page?
  end

  test "part_front is the address of the front of each part of the site, and nothing for a page of none" do
    assert_equal read_path, part_front( "journal" )
    assert_equal see_path, part_front( "gallery" )
    assert_equal listen_path, part_front( "records" )
    assert_equal watch_path, part_front( "videos" )
    assert_equal code_path, part_front( "code" )
    assert_equal map_path, part_front( "map" )
    assert_equal Setting::PARTS.sort, %w[ journal gallery records videos code map ].sort
    assert_nil part_front( nil )
    assert_nil part_front( "about" )
  end

  test "a page of none of the parts is given the type that no part is" do
    [ [ "pages", "search" ], [ "settings", "edit" ], [ "photo_dwells", "index" ] ].each do |controller_value, action_value|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      assert_equal ApplicationHelper::NAVIGATION_TYPE_OF_NO_PART, navigation_type, "#{ controller_value }##{ action_value }"
    end
  end
end

#	application_helper_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
