require "test_helper"

class TranslatedPagesTest < ActionDispatch::IntegrationTest
  FRENCH = { "Accept-Language" => "fr-FR,fr;q=0.9,en-US;q=0.8,en;q=0.7" }.freeze
  GERMAN = { "Accept-Language" => "de-DE,de;q=0.9" }.freeze
  BADGE = "https://img.shields.io/badge/-US%20English-000?logo=mcdonalds&logoColor=FFBB0E".freeze

  # the entries of the timeline and of the lists are written in the code now (Resume), so none is made here
  # setup do
  #   @milestone = Milestone.create!( kind: :work, title: "crew member", organization: "Somewhere", location: "France", starts_on: Date.new( 2023, 7, 1 ), ends_on: Date.new( 2023, 8, 1 ) )
  #   Skill.create!( category: :languages, name: "US English", badge_url: BADGE )
  #   Skill.create!( category: :licenses, name: "\u{1F1EA}\u{1F1FA}\u{1F1EB}\u{1F1F7} B (automatic car)" )
  # end

  test "a French guest reads the navigation and the page about him in French, and is told which language it is" do
    get root_path, headers: FRENCH
    assert_response :success
    assert_includes response.headers[ "Vary" ], "Accept-Language"
    assert_select "html[lang=?]", "en"
    assert_select "span#see[lang=?]", "fr", text: "galerie"
    assert_select "span#listen[lang=?]", "fr", text: "sons"
    # assert_select "span#search", text: "recherche"
    # assert_select "input[name=q][placeholder=?]", "recherche"
    assert_select "span#search", text: "rechercher"
    assert_select "input[name=q][placeholder=?]", "rechercher"
    assert_select "#contact_form_section[lang=?]", "fr"
    # assert_select "h2 [data-rewrite-heading-target=text]", text: "Vous souhaitez me contacter\u00A0?"
    # assert_select "h2 [data-rewrite-heading-target=text]", text: "Souhaitez-vous me contacter\u202F?"
    assert_select "h2 [data-rewrite-heading-target=text]", text: "Voulez-vous me contacter\u202F?"
    assert_select "h2[data-rewrite-heading-replacement-value=?]", "Je vous répondrai… ou\u00A0pas."
    # assert_select "label[for=message_name]", text: "Quel est votre nom\u00A0?"
    assert_select "label[for=message_name]", text: "Comment vous appelez-vous\u202F?"
    # assert_select "input[placeholder=?]", "courriel"
    # assert_select "label[for=message_email_address]", text: "Quelle est votre adresse électronique\u202F?"
    # assert_select "input[placeholder=?]", "adresse électronique"
    assert_select "label[for=message_email_address]", text: "Quel est votre courriel\u202F?"
    assert_select "input[placeholder=?]", "courriel"
    assert_select "input[type=submit][value=?]", "Envoyer"
    assert_select ".skills_group h3", text: "permis"
    # assert_select "li[lang=?]", "fr", text: "\u{1F1EA}\u{1F1FA}\u{1F1EB}\u{1F1F7} B78 (boîte automatique)"
    assert_select "li[lang=?]", "fr", text: "\u{1F1EA}\u{1F1FA}\u{1F1EB}\u{1F1F7} B78 (véhicules à changement de vitesse automatique)"
    assert_select "li[lang=?] img.skill_badge[alt=?][src=?]", "fr", "anglais US", BADGE.sub( "US%20English", "anglais%20US" )
    assert_select ".resume_timeline h2", text: "chronologie"
    assert_select "p.timeline_dates[lang=?]", "fr", text: "de juillet 2023 à\u00A0août 2023"
    assert_select "p.timeline_location[lang=?]", "fr", text: "France"
    # a name borne in France is French, whatever the visitor's language
    #   assert_select "p.timeline_organization[lang=?]", "fr", text: "Somewhere"
    assert_select "p.timeline_organization[lang=?]", "fr", text: "Ép!c"
    #   # what he wrote in the back end is shown as written
    #   assert_select "h3.timeline_title:not([lang])", text: "crew member"
    # what he wrote is shown as written, but for the milestones he had translated
    # assert_select "h3.timeline_title:not([lang])", text: "équipier polyvalent"
    assert_select "h3.timeline_title:not([lang])", text: "licence de sciences humaines et sociales mention psychologie"
    assert_select "h3.timeline_title[lang=?]", "fr", text: "équipier polyvalent", count: 2
  end

  # Karl, 2026-12-24: "everything that I mention only"
  MILESTONES = {
    "waiter and KP" => [ "waiter and KP", "serveur et plongeur", "Kellner und Küchenhilfe", "ウエーターと皿洗い" ],
    # "équipier polyvalent" => [ "multi-skilled team member", "équipier polyvalent", "vielseitiges Teammitglied", "多能な従業員" ],
    "équipier polyvalent" => [ "jack of all trades", "équipier polyvalent", "vielseitiges Teammitglied", "多能な従業員" ],
    "stagiaire-psychologue" => [ "psychology intern", "stagiaire-psychologue", "Psychologie\u00ADpraktikant", "心理実習生" ],
    "web developer stagiaire" => [ "web developer intern", "web developer stagiaire", "Web\u00ADentwickler im Praktikum", "ウェブサイト開発の実習生" ],
    # nil: as he wrote it
    "web designer" => [ nil, nil, "Webdesigner", nil ],
    "birth" => [ "birth", "naissance", "Geburt", "誕生" ],
    "probable former life" => [ "probable former life", "probable vie antérieure", "wahrschein\u00ADliches früheres Leben", "恐らく前世" ]
  }.freeze
  test "the milestones he names are read in the guest's language and marked so, every other one is as he wrote it" do
    %w[ en fr de ja ].each_with_index do |language, column|
      get root_path, headers: { "Accept-Language" => language }

      written = Resume::TIMELINE.map { |entry| [ MILESTONES.dig( entry[ :title ], column ) || entry[ :title ], ( language if language != "en" && MILESTONES.dig( entry[ :title ], column ) ) ] }
      assert_equal written, css_select( "li.timeline_entry:not(.timeline_entry_filler) h3.timeline_title" ).map { |title| [ title.text, title[ "lang" ] ] }, language
      assert_select "li.timeline_entry_filler h3.timeline_title:not([lang])", text: "It’s a secret to everybody.", count: 5
    end
  end

  test "a date and a place written in words are read in the guest's language too" do
    { "en" => [ "nineties", "countless cycles of entropy ago", "probable former world" ],
      "fr" => [ "années quatre-vingt-dix", "il y a d’innombrables cycles d’entropie", "probable monde antérieur" ],
      "de" => [ "Neunziger\u00ADjahre", "vor unzähligen Entropie\u00ADzyklen", "wahrscheinliche frühere Welt" ],
      "ja" => [ "90年代", "数え切れないほどのエントロピーの循環を遡る昔", "恐らく前の世界" ] }.each do |language, ( decade, once, world )|
      get root_path, headers: { "Accept-Language" => language }

      marked = language == "en" ? ":not([lang])" : "[lang=#{ language }]"
      assert_select "li.timeline_entry_birth p.timeline_dates#{ marked }", text: decade, count: 1
      assert_select "li.timeline_entry_birth p.timeline_dates#{ marked }", text: once, count: 1
      assert_select "li.timeline_entry_birth p.timeline_location#{ marked }", text: world, count: 1
    end
  end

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
    # never the page about him, whose header is his names
    get root_path, headers: FRENCH
    assert_select "#section_preposition", count: 0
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

  test "a German guest reads them in German, its nouns capitalized" do
    get root_path, headers: GERMAN
    # assert_select "span#read", text: "Zeitung"
    assert_select "span#read", text: "Journal"
    assert_select "span#see", text: "Galerie"
    # assert_select "span#listen", text: "Schallplatten"
    assert_select "span#listen", text: "Musik"
    assert_select "span#search", text: "suchen"
    # assert_select "label[for=message_name]", text: "Wie heißen Sie?"
    # the label is set in capitals, so its Eszett is the capital one
    # assert_select "label[for=message_name]", text: "Wie heiẞen Sie?"
    # spelled with its ß, which is marked for the stylesheet to draw as the capital
    assert_select "label[for=message_name]", text: "Wie heißen Sie?"
    assert_select "label[for=message_name] .eszett > span", text: "ß"
    assert_select ".skills_group h3[lang=?]", "de", text: "Führer\u00ADscheine"
    # assert_select "li img.skill_badge[src=?]", BADGE.sub( "US%20English", "US%20Englisch" )
    assert_select "li img.skill_badge[alt=?][src=?]", "US-Englisch", BADGE.sub( "US%20English", "US--Englisch" )
    assert_select "p.timeline_dates", text: "von Juli 2023 bis\u00A0August 2023"
    assert_select "p.timeline_location[lang=?]", "de", text: "Frankreich"
    assert_select "input[type=submit][value=?]", "Senden"
  end

  test "a Japanese guest reads them in Japanese, the year before the month" do
    get root_path, headers: { "Accept-Language" => "ja-JP,ja;q=0.9,en-US;q=0.8" }
    assert_select "span#see[lang=?]", "ja", text: "ギャラリー"
    assert_select "span#listen[lang=?]", "ja", text: "音楽"
    assert_select "span#read", text: "ジャーナル"
    # assert_select "span#search", text: "探す"
    assert_select "span#search", text: "検索する"
    # assert_select "h2 [data-rewrite-heading-target=text]", text: "ご連絡をご希望ですか？"
    assert_select "h2 [data-rewrite-heading-target=text]", text: "私に連絡したいですか？"
    assert_select "h2[data-rewrite-heading-replacement-value=?]", "返事をするかもしれませんし、しないかもしれません。"
    # assert_select "label[for=message_name]", text: "お名前は何とおっしゃいますか？"
    assert_select "label[for=message_name]", text: "名前は何ですか？"
    assert_select "label[for=message_phone_number]", text: "電話番号は何番ですか？"
    assert_select "label[for=message_email_address]", text: "メールアドレスは何ですか？"
    assert_select "label[for=message_body]", text: "私に何を伝えたいですか？"
    assert_select "input[placeholder=?]", "名前"
    assert_select ".skills_group h3", text: "免許"
    assert_select "li img.skill_badge[src=?]", BADGE.sub( "US%20English", ERB::Util.url_encode( "英語ＵＳ" ) )
    # assert_select "li", text: "\u{1F1EA}\u{1F1FA}\u{1F1EB}\u{1F1F7} Ｂ７８（ＡＴ限定）"
    assert_select "li", text: "\u{1F1EA}\u{1F1FA}\u{1F1EB}\u{1F1F7} Ｂ７８（ＡＴ車に限る）"
    assert_select "p.timeline_dates", text: "2023年7月から2023年8月まで"
    assert_select "p.timeline_location[lang=?]", "ja", text: "フランス"
    assert_select "input[type=submit][value=?]", "送信"
  end

  test "everyone else reads the pages as written, with nothing marked" do
    get root_path, headers: { "Accept-Language" => "es-ES,es;q=0.9" }
    assert_select "span#see:not([lang])", text: "gallery"
    assert_select "span#listen:not([lang])", text: "records"
    assert_select "#contact_form_section:not([lang])"
    assert_select "label[for=message_name]", text: "What’s your name?"
    assert_select ".skills_group h3:not([lang])", text: "licenses"
    assert_select "li:not([lang]) img.skill_badge[src=?]", BADGE
    assert_select "p.timeline_dates:not([lang])", text: "from July 2023 to\u00A0August 2023"
    assert_select "p.timeline_location:not([lang])", text: "France"
    assert_select "input[type=submit][value=?]", "Send"
  end

  test "a place with no translation is shown as written, unmarked" do
    #   @milestone.update!( location: "probable former world" )
    #   get root_path, headers: { "Accept-Language" => "ja" }
    # get root_path, headers: { "Accept-Language" => "ja" }
    # assert_select "p.timeline_location:not([lang])", text: "probable former world"
    # every place of the timeline has its translation since 2026-12-24, so one that has none is lent to it, with a date in words that has none either
    lent = Milestone.new( kind: :birth, title: "crew member", organization: "Somewhere", location: "Lyon", date_label: "once upon a time" )
    replacing( Resume, :milestones, -> { [ lent ] } ) { get root_path, headers: { "Accept-Language" => "ja" } }
    assert_select "p.timeline_location:not([lang])", text: "Lyon"
    assert_select "h3.timeline_title:not([lang])", text: "crew member"
    assert_select "p.timeline_dates:not([lang])", text: "once upon a time"
    assert_select "p.timeline_organization:not([lang])", text: "Somewhere"

    get root_path, headers: { "Accept-Language" => "ja" }
    #   assert_select "p.timeline_organization:not([lang])", text: "Somewhere"
    assert_select "p.timeline_organization:not([lang])", text: "Qwasar Silicon Valley"
  end

  test "the French date line elides its \"de\" before April, August and October" do
    #   @milestone.update!( starts_on: Date.new( 2023, 4, 1 ), ends_on: nil )
    #   get root_path, headers: FRENCH
    #   assert_select "p.timeline_dates", text: "d’avril 2023 à\u00A0aujourd’hui"
    get root_path, headers: FRENCH
    assert_select "p.timeline_dates", text: "d’août 2015 à\u00A0janvier 2016"
  end

  private
    # minitest 6 no longer ships stub: a class method is swapped for the length of the block, then put back
    def replacing( object, name, with )
      original = object.method( name )
      object.define_singleton_method( name, &with )
      yield
    ensure
      object.define_singleton_method( name, original )
    end
end

#	translated_pages_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
