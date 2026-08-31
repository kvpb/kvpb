require "test_helper"

# The second switch, to the right of the light switch: for dyslexic readers in the journal, for colorblind visitors in the code and, if that is chosen, on the map. What it does is done in the browser; what is tested here is where it is and what it is told
class SecondSwitchTest < ActionDispatch::IntegrationTest
  test "the journal has one for dyslexic readers, off, whose bubble is its name" do
    get read_path

    assert_select "#theme_toggle + #second_toggle.dyslexic[role='switch'][aria-checked='false'][aria-labelledby='second_toggle_hint']", count: 1
    assert_select "#second_toggle_hint[popover='hint'][role='tooltip']", text: "dyslexic?", count: 1
    assert_select "#theme_toggle ~ [popover]", count: 1
  end

  test "the bubble is in the visitor's language" do
    { "fr" => "dyslexique\u202F?", "de" => "legasthenisch?" }.each do |language, words|
      get read_path, headers: { "Accept-Language" => language }
      assert_select "#second_toggle_hint[lang='#{ language }']", text: words
    end
  end

  test "the code has one for colorblind visitors, off, whose bubble is its name" do
    create_repository
    { "en" => "colorblind?", "fr" => "daltonien\u202F?", "de" => "farbenblind?" }.each do |language, words|
      get code_path, headers: { "Accept-Language" => language }

      assert_select "#theme_toggle + #second_toggle.colorblind[role='switch'][aria-checked='false']", count: 1
      assert_select "#second_toggle_hint", text: words, count: 1
    end
  end

  test "the map has one only when that is chosen, for a ground whose colors could be mistaken for one another" do
    publish_places( [ "Zion", 37.2982, -113.0263 ] )
    get map_path
    assert_select "#second_toggle, #map_sight", count: 0

    { "drawing" => 0, "streets" => 1, "satellite" => 1 }.each do |ground, count|
      Setting.current.update!( choices: { map_switch: "colorblind", map_ground: ground } )
      get map_path
      assert_select "#theme_toggle + #second_toggle.colorblind", { count: count }, ground
      assert_select "#map_view.#{ ground } filter#map_sight", { count: count }, ground
    end
  end

  test "neither the page about Karl nor the gallery has one" do
    sign_in_as( users( :one ) )

    [ root_path, see_path ].each do |path|
      get path
      assert_select "#theme_toggle", count: 1
      assert_select "#second_toggle", count: 0
    end
  end

  test "no page of a status code has any switch" do
    get "/404"

    assert_select "#theme_toggle, #second_toggle", count: 0
  end

  test "it is remembered for the session, or from one visit to the next when that is chosen" do
    get read_path
    assert_select "#second_toggle[data-second-switch-memory-value='session']"

    Setting.current.update!( choices: { switch_memory: "kept", switch_colors: "same" } )

    get read_path
    assert_select "#second_toggle.same[data-second-switch-memory-value='kept']"
  end

  test "each has the icon chosen for it, the first of the two unless it is" do
    create_repository
    { read_path => %w[ letters mirror ], code_path => %w[ cones halves ] }.each do |path, icons|
      Setting.current.update!( choices: {} )
      get path
      assert_select "#second_toggle.#{ icons.first }", count: 1

      Setting.current.update!( choices: { dyslexic_icon: "mirror", colorblind_icon: "halves" } )
      get path
      assert_select "#second_toggle.#{ icons.last }", count: 1
    end
  end
end

#	second_switch_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
