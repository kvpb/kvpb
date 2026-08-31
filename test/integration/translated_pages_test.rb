require "test_helper"

class TranslatedPagesTest < ActionDispatch::IntegrationTest
  FRENCH = { "Accept-Language" => "fr-FR,fr;q=0.9,en-US;q=0.8,en;q=0.7" }.freeze
  GERMAN = { "Accept-Language" => "de-DE,de;q=0.9" }.freeze

  test "the gallery names itself and writes its dates in the guest's language, his words staying as he wrote them" do
    album = Album.create!( title: "Roma, sometime", published_at: 1.day.ago )
    album.photos.create!( position: 1 ).image.attach( io: File.open( file_fixture( "sample.jpg" ) ), filename: "one.jpg", content_type: "image/jpeg" )
    album.update!( taken_from: Date.new( 2024, 5, 1 ), taken_until: Date.new( 2024, 5, 28 ) )
    album.photos.first.update!( taken_at: Time.utc( 2018, 7, 31, 12 ) )

    get see_path, headers: GERMAN
    assert_select "#section_header .section_line_en[lang=?]", "de"
    assert_select "#section_possessive", text: "s"
    assert_select "#section_header .section_name[data-short=?]", "GLR", text: "Galerie"
    get album_path( album ), headers: GERMAN
    assert_select "span.album_date[lang=?]", "de", text: "31. Juli 2018"

    assert_select "#section_preposition", count: 0

    # French says it in the poetic inversion: "de", the word mark in the room left for it, then "la galerie"
    get see_path, headers: FRENCH
    assert_select "#section_header .section_line_en[lang=?]", "fr"
    assert_select "#section_preposition", text: "de"
    assert_select "#section_preposition[data-article=?]", "la"
    assert_select "#section_preposition + .wordmark_room"
    assert_select "#section_possessive", text: "la"
    assert_select "#section_header .section_name[data-short=?]", "GLR", text: "galerie"
    assert_select "#section_label_ja .section_name_ja", text: "ギャラリー"
    get album_path( album ), headers: FRENCH
    assert_select "span.album_date[lang=?]", "fr", text: "31 juillet 2018"

    get see_path, headers: { "Accept-Language" => "ja" }
    assert_select "#section_header .section_name", text: "gallery"
    assert_select "#section_label_ja .section_name_ja", text: "ギャラリー"

    get see_path
    assert_select "#section_header .section_name", text: "gallery"
    assert_select "#section_header .section_line_en:not([lang])"
    get album_path( album )
    assert_select "span.album_date:not([lang])", text: "July 31, 2018"
    assert_equal "from May 1, 2024 to May 28, 2024", album.reload.captured_period_label
  end

  test "the pictures with no date are named in the guest's language on their page, on their square of the site map and nowhere in the address, and the buttons are too" do
    dated = Album.create!( title: "One", published_at: 1.day.ago )
    timeless = Album.create!( title: "Two", published_at: 1.day.ago )
    [ dated, timeless ].each { |album| album.photos.create!( position: 1 ).image.attach( io: File.open( file_fixture( "sample.jpg" ) ), filename: "one.jpg", content_type: "image/jpeg" ) }
    dated.update!( taken_from: Date.new( 2022, 5, 1 ), taken_until: Date.new( 2022, 5, 28 ) )

    { FRENCH => [ "fr", "sans date", "suivante", "précédente" ], GERMAN => [ "de", "irgendwann", "nächstes Jahr", "vorheriges Jahr" ], { "Accept-Language" => "ja" } => [ "ja", "いつか", "翌年", "前年" ] }.each do |guest, ( language, name, following, preceding )|
      get see_path( year: "OUTATIME" ), headers: guest
      assert_select "h2.gallery_heading.sometime[lang=?]", language, text: name
      assert_select "#year_map a[href='#{ see_path( year: "OUTATIME" ) }'] .year_map_year[lang='#{ language }']", text: name
      assert_select "#footer_menu a[lang='#{ language }'][href='#{ see_path( year: 2022 ) }']", text: following

      # a year is the same in every language, and is marked as none
      get see_path( year: 2022 ), headers: guest
      assert_select "h2.gallery_heading:not([lang]):not(.sometime)", text: "2022"
      assert_select "#footer_menu a[lang='#{ language }'][href='#{ see_path( year: "OUTATIME" ) }']", text: preceding
    end

    get see_path( year: "OUTATIME" )
    assert_select "h2.gallery_heading.sometime:not([lang])", text: "sometime"
    assert_select "#footer_menu a:not([lang])", text: "next year"
  end

  test "the word above the number of a status code's page is in the guest's language" do
    { "en" => "code", "fr" => "code", "de" => "Code", "ja" => "コード" }.each do |language, word|
      get "/404", headers: { "Accept-Language" => language }

      assert_select "#error_label > .error_real", text: word, count: 1
      # its letters are drawn one by one, and there are as many boxes as 'I am', which they become, has characters, or 'オレノナハ' in Japanese
      drawn = css_select( "#error_label .c" ).map { |box| box[ "style" ][ /--from: '(.?)'/, 1 ] }
      assert_equal word, drawn.join
      # assert_equal 4, drawn.size
      assert_equal ( language == "ja" ? 5 : 4 ), drawn.size
      assert_no_match( /erreur|Fehler|エラー/, css_select( "main" ).text )
    end
  end

  test "an album's span of days is written in each language, the first of a month being 1er in French" do
    span = Album.new( taken_from: Date.new( 2024, 5, 1 ), taken_until: Date.new( 2024, 5, 28 ) )
    one = Album.new( taken_from: Date.new( 2024, 5, 1 ), taken_until: Date.new( 2024, 5, 1 ) )
    wording = %w[ en fr de ja ].to_h do |language|
      Current.language = language
      [ language, [ one.captured_period_label, span.captured_period_label ] ]
    end
    assert_equal [ "May 1, 2024", "from May 1, 2024 to May 28, 2024" ], wording[ "en" ]
    assert_equal [ "1er mai 2024", "du 1er mai 2024 au\u00A028 mai 2024" ], wording[ "fr" ]
    assert_equal [ "1. Mai 2024", "vom 1. Mai 2024 bis\u00A0zum\u00A028. Mai 2024" ], wording[ "de" ]
    assert_equal [ "2024年5月1日", "2024年5月1日から2024年5月28日まで" ], wording[ "ja" ]
  ensure
    Current.language = nil
  end
end
