require "test_helper"

class ManualTranslationTest < ActiveSupport::TestCase
  include ManualTranslation

  test "the browser's first language with words here is served, whatever the country of its tag" do
    assert_equal "fr", ManualTranslation.language_preferred( "fr-BE,fr;q=0.9,en-US;q=0.8,en;q=0.7" )
    assert_equal "de", ManualTranslation.language_preferred( "de-AT" )
    assert_equal "de", ManualTranslation.language_preferred( "es-ES, de;q=0.5" )
    assert_equal "fr", ManualTranslation.language_preferred( "en;q=0.1, fr;q=0.9" )
    assert_equal "ja", ManualTranslation.language_preferred( "ja-JP,ja;q=0.9,en;q=0.8" )
    [ nil, "", "es-ES,es;q=0.9", "zh-TW", "*", "fr;q=0" ].each { |header| assert_equal "en", ManualTranslation.language_preferred( header ), header.inspect }
  end

  test "a word is given in the guest's language, and left as written where it has none" do
    Current.language = "de"
    assert_equal "Galerie", manually_translate( "gallery" )
    assert_equal "Zeitgeist", manually_translate( "Zeitgeist" )
    Current.language = "fr"
    assert_equal "galerie", manually_translate( "gallery" )
    # assert_equal "frameworks", manually_translate( "frameworks" )
    assert_equal "environnements de développement", manually_translate( "frameworks" )
    assert_equal "code", manually_translate( "code" )
    assert_equal "avril", manually_translate( "April" )
    [ "en", nil ].each do |language|
      Current.language = language
      assert_equal "gallery", manually_translate( "gallery" )
      assert_nil translation_language
    end
  end

  test "words the table holds are in the guest's language, others in none, and English marks nothing" do
    Current.language = "fr"
    assert_equal "fr", language_of( "stagiaire-psychologue" )
    assert_nil language_of( "web designer" )
    Current.language = "en"
    assert_nil language_of( "stagiaire-psychologue" )
    assert_equal "psychology intern", manually_translate( "stagiaire-psychologue" )
  end

  test "Japanese has a word for every line, and writes a month after its year" do
    # ManualTranslation::WORDS.each { |words, translations| assert translations[ :ja ], words }
    # but the one line he wants in German alone
    lines = ManualTranslation::WORDS.except( "web designer" )
    lines.each { |words, translations| assert translations[ :ja ], words }
    # lines.each { |words, translations| assert_no_match( /[A-Za-z]/, translations[ :ja ].gsub( /%\{\w+\}/, "" ), words ) }
    # nor does a name change its letters
    lines.each { |words, translations| assert_no_match( /[A-Za-z]/, translations[ :ja ].gsub( /%\{\w+\}|OpenStreetMap/, "" ), words ) }
    Current.language = "ja"
    # assert_equal "探す", manually_translate( "search" )
    assert_equal "検索する", manually_translate( "search" )
    assert_equal "2023年7月", manually_translate( "%{month} %{year}" ) % { month: manually_translate( "July" ), year: 2023 }
  end

  # the capital written into the text, no longer done: see capitalizable_eszett in the helper's own test
  # test "capitals keep the Eszett" do
  #   assert_equal "Wie heiẞen Sie?", keep_eszett( "Wie heißen Sie?" )
  #   assert_equal "Name", keep_eszett( "Name" )
  # end

  test "the header has its own routine, each language's title written for it" do
    section = { label: "gallery", abbreviation: "GLR", label_ja: "ギャラリー" }
    Current.language = "de"
    assert_equal section.merge( label: "Galerie", language: "de", possessive: "s" ), manually_translate_header( section )
    Current.language = "fr"
    assert_equal section.merge( label: "galerie", language: "fr", preposition: "de", possessive: "la" ), manually_translate_header( section )
    back_end = { label: "back end", abbreviation: "BE" }
    assert_equal back_end, manually_translate_header( back_end )
    [ "en", "ja", nil ].each do |language|
      Current.language = language
      assert_equal section, manually_translate_header( section )
    end
    ManualTranslation::HEADERS.each_value { |names| assert_empty names.keys - ManualTranslation::HEADER_FORMS.keys }
  end

  test "every word is given in languages the site has, and every list of the page about him has its heading in German" do
    ManualTranslation::WORDS.each_value { |words| assert_empty words.keys.map( &:to_s ) - ManualTranslation::LANGUAGES }
    Skill::DISPLAYED_CATEGORIES.each { |category| assert ManualTranslation::WORDS.dig( Skill::CATEGORY_LABELS.fetch( category ), :de ), category }
  end
end

#	manual_translation_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
