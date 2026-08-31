require "test_helper"

# The name of a part of the site, in the header of its pages, leads to the front of the part (Karl, 2026-12-21: "clicking the name of the part of the website must bring back to the root of the part of the website. In this
# case clicking '’s gallery' redirects to the gallery entrance"); a part that has nothing yet has no front to lead to, as its entry in the navigation is no link either, and the header of the front of the site, which names no part, is none
class SectionHeaderTest < ActionDispatch::IntegrationTest
  test "the name of the gallery, in the header of each of its pages, leads to the front of the gallery, the Japanese of it with it" do
    album = Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )

    [ see_path, album_path( album ) ].each do |path|
      get path

      assert_response :success, path
      assert_select "#section_header a[href='#{ see_path }']", count: 1
      assert_select "#section_header a #section_possessive", count: 1
      assert_select "#section_header a #section_label_ja", count: 1
    end
  end

  test "the name of the part is its own spans, in English and in Japanese, which the 's and the の are not in — they are what blinks, and what does not, when the link is pointed at" do
    Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )

    get see_path

    assert_response :success
    assert_select "#section_header a .section_name", text: "gallery", count: 1
    assert_select "#section_header a #section_label_ja .section_name_ja", text: "ギャラリー", count: 1
    assert_select "#section_header a #section_label_ja .section_genitive", text: "の", count: 1
    assert_select "#section_header a #section_possessive", text: "’s", count: 1
    assert_select "#section_header .section_name #section_possessive, #section_header .section_name .section_genitive, #section_header .section_name_ja .section_genitive", count: 0
  end

  test "each line of the header is a line of the controller that sees that it stays on one line, with what it says in full and what it says abbreviated: the part's name in English and in Japanese, and Karl's names" do
    Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )

    get see_path

    assert_select "#section_header[data-controller='header-fit']", count: 1
    assert_select "#section_header [data-header-fit-target='line'][data-plan='part']", count: 2
    assert_select "#section_header .section_line_en .section_name[data-text][data-full='gallery'][data-short='GLR']", count: 1
    assert_select "#section_header #section_label_ja .section_name_ja[data-text][data-full='ギャラリー'][data-short='ギラリ']", count: 1

    get root_path

    assert_select "#section_header.name_header[data-controller='header-fit']", count: 1
    # assert_select "#section_header [data-header-fit-target='line'][data-plan='name']", count: 4
    # assert_select ".name_header_primary[data-full='Vincent Pierre Bertin'][data-short='V. P. B.']", count: 1
    # assert_select ".name_header_aka[data-full='Thomas George West'][data-short='T. G. W.']", count: 1
    # assert_select ".name_header_primary_ja[data-short='ビ・ピ・ベ']", count: 1
    # assert_select ".name_header_aka_ja[data-short='ト・ジ・ウ']", count: 1
    assert_select "#section_header [data-header-fit-target='line'][data-plan='name']", count: 2
    assert_select "#section_header [data-header-fit-target='line'][data-plan='name_ja']", count: 2
    assert_equal [ "V. P. Bertin", "V. P. B." ], JSON.parse( css_select( ".name_header_primary" ).first[ "data-forms" ] )
    assert_equal [ "T. G. West", "T. G. W." ], JSON.parse( css_select( ".name_header_aka" ).first[ "data-forms" ] )
    # assert_equal [ "ベルティン" ], JSON.parse( css_select( ".name_header_primary_ja" ).first[ "data-forms" ] )
    assert_equal [ "ベルタン" ], JSON.parse( css_select( ".name_header_primary_ja" ).first[ "data-forms" ] )
    assert_equal [ "ウェスト" ], JSON.parse( css_select( ".name_header_aka_ja" ).first[ "data-forms" ] )
    assert_equal "name_header_primary", css_select( ".name_header_aka" ).first[ "data-follows" ]
    assert_equal "name_header_primary_ja", css_select( ".name_header_aka_ja" ).first[ "data-follows" ]
    assert_select ".name_header_primary[data-follows], .name_header_primary_ja[data-follows]", count: 0
  end

  # の stands under the middle of the small s, and every kana after his name is as far from the one before it as is seen, in every browser (Karl, 2026-12-23): the size of the small capitals is the stylesheet's and not the
  # browser's, and each kana comes with the white its square leaves on either side of it, which it is drawn back by
  test "the small words of the header are small capitals of the stylesheet's own, and every kana of its Japanese is set by what is drawn of it" do
    Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )
    Article.create!( headline: "An article", body: "A line.", published_at: 1.day.ago )

    { see_path => "ギャラリー", "/journal" => "ジャーナル" }.each do |path, name|
      get path

      assert_select "#section_possessive .small_capitals", text: "s", count: 1
      assert_equal [ "の" ], css_select( ".section_genitive > .kana[style*='--white_before'][style*='--white_after']" ).map( &:text ), path
      assert_equal name.chars, css_select( ".section_name_ja > .kana[style*='--white_before'][style*='--white_after']" ).map( &:text ), path

      get path, headers: { "Accept-Language" => "fr" }

      assert_select "#section_preposition .small_capitals", text: "de", count: 1
      assert_select "#section_possessive .small_capitals", text: path == see_path ? "la" : "le", count: 1
    end
  end

  test "the header of a part that has nothing yet, which only Karl can see, is no link" do
    sign_in_as( users( :one ) )

    get see_path

    assert_response :success
    assert_select "#section_header.section_empty", count: 1
    assert_select "#section_header a", count: 0
  end

  test "the header of the front of the site names no part and leads nowhere" do
    get root_path

    assert_response :success
    assert_select "#section_header.name_header", count: 1
    assert_select "#section_header a", count: 0
  end
end

#	section_header_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
#
