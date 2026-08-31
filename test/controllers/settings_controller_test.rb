require "test_helper"

class SettingsControllerTest < ActionDispatch::IntegrationTest
  test "edit requires a signed-in admin" do
    get settings_path
    assert_redirected_to root_path

    sign_in_as( users( :two ) )
    get settings_path
    assert_redirected_to root_path
  end

  test "update requires a signed-in admin" do
    patch settings_path, params: { setting: { twitter_visible: "1" } }
    assert_redirected_to root_path
    assert_not Setting.current.twitter_visible?
  end

  test "edit renders for a signed-in admin" do
    sign_in_as( users( :one ) )

    get settings_path

    assert_response :success
    assert_select "#section_header", text: /back end/i
    assert_select "input[type=checkbox][name='setting[twitter_visible]']"
    assert_select "input[type=checkbox][name='setting[github_visible]']"
    assert_select "input[type=checkbox][name='setting[youtube_visible]']"
    assert_select "input[type=checkbox][name='setting[featured_works_visible]']"
  end

  test "update shows and hides the menu entries" do
    sign_in_as( users( :one ) )

    patch settings_path, params: { setting: { twitter_visible: "1", github_visible: "0", youtube_visible: "1" } }

    assert_redirected_to settings_path
    assert Setting.current.twitter_visible?
    assert_not Setting.current.github_visible?
    assert Setting.current.youtube_visible?
  end

  test "the featured works' square on the gallery's map is off until an admin switches it on, and can be switched off again" do
    sign_in_as( users( :one ) )
    assert_not Setting.current.featured_works_visible?

    patch settings_path, params: { setting: { featured_works_visible: "1" } }
    assert Setting.current.featured_works_visible?

    patch settings_path, params: { setting: { featured_works_visible: "0" } }
    assert_not Setting.current.featured_works_visible?
  end

  test "what can be done in several ways is picked from the settings, one way at a time, and nothing but what there is to pick from" do
    sign_in_as( users( :one ) )
    get settings_path
    Setting::CHOICES.each { |name, values| assert_select "select[name='setting[choices][#{ name }]'] option", count: values.length }

    patch settings_path, params: { setting: { choices: { journal_format: "modern", journal_width: "nowhere" } } }

    assert_equal "modern", Setting.current.choice( :journal_format )
    assert_equal Setting::CHOICES[ :journal_width ].first, Setting.current.choice( :journal_width )
  end

  test "the parts the menu shows are ticked, all of them to begin with" do
    sign_in_as( users( :one ) )
    get settings_path
    assert_select "input[name='setting[parts_shown][]'][checked]", count: Setting::PARTS.length

    patch settings_path, params: { setting: { parts_shown: [ "", "journal", "gallery" ] } }
    assert_equal Setting::PARTS - %w[ journal gallery ], Setting.current.parts_hidden

    patch settings_path, params: { setting: { twitter_visible: "1" } }
    assert_equal Setting::PARTS - %w[ journal gallery ], Setting.current.parts_hidden
  end

  test "the parts with words running behind them are ticked, the map alone to begin with, and the gallery can't be" do
    sign_in_as( users( :one ) )
    get settings_path
    assert_select "input[name='setting[announcements_in][]'][type=checkbox]", count: Setting::PARTS.length - 1
    assert_select "input[name='setting[announcements_in][]'][checked]", count: 1
    assert_select "input[name='setting[announcements_in][]'][value='map'][checked]", count: 1
    assert_select "input[name='setting[announcements_in][]'][value='gallery']", count: 0

    patch settings_path, params: { setting: { announcements_in: [ "", "journal", "gallery" ] } }
    assert_equal %w[ journal ], Setting.current.announcements_in

    patch settings_path, params: { setting: { twitter_visible: "1" } }
    assert_equal %w[ journal ], Setting.current.announcements_in
  end

  test "the pieces of the code part's pages are ticked, all of them to begin with, and each can be taken away" do
    sign_in_as( users( :one ) )
    get settings_path
    assert_select "input[name='setting[code_pieces_shown][]'][checked]", count: Setting::CODE_PIECES.length

    patch settings_path, params: { setting: { code_pieces_shown: [ "", *( Setting::CODE_PIECES - %w[ blame raw ] ) ] } }
    assert_equal %w[ blame raw ], Setting.current.code_pieces_hidden

    patch settings_path, params: { setting: { twitter_visible: "1" } }
    assert_equal %w[ blame raw ], Setting.current.code_pieces_hidden
  end

  test "a guest can't switch the featured works' square on" do
    patch settings_path, params: { setting: { featured_works_visible: "1" } }

    assert_not Setting.current.featured_works_visible?
  end

  test "the menu hides Twitter\\X and YouTube by default and keeps their markup out of the page, but shows GitHub" do
    get root_path

    assert_select "#checkout_TwitterX", false
    assert_select "#checkout_GitHub"
    assert_select "#checkout_YouTube", false
  end

  test "the menu shows Twitter\\X and YouTube once they are turned on, and hides GitHub once it is turned off" do
    Setting.current.update!( twitter_visible: true, github_visible: false, youtube_visible: true )

    get root_path

    assert_select "#checkout_TwitterX"
    assert_select "#checkout_GitHub", false
    assert_select "#checkout_YouTube"
  end

  # test "the settings page offers every part of the site for the word mark to lead back to, the gallery's ticked" do
  #   sign_in_as( users( :one ) )
  #   get settings_path
  #
  #   assert_response :success
  #   Setting::PARTS.each do |part|
  #     assert_select "input[type=checkbox][name='setting[wordmark_stays_in][]'][value='#{ part }']", count: 1, message: part
  #   end
  #   assert_select "input[type=checkbox][name='setting[wordmark_stays_in][]'][checked]", count: 1
  #   assert_select "input[type=checkbox][name='setting[wordmark_stays_in][]'][value='gallery'][checked]", count: 1
  # end
  test "the settings page offers every part of the site for the word mark to lead back to, none ticked to begin with (the gallery's was un-set, 2026-12-21), and the gallery's once it is set" do
    sign_in_as( users( :one ) )
    get settings_path

    assert_response :success
    Setting::PARTS.each do |part|
      assert_select "input[type=checkbox][name='setting[wordmark_stays_in][]'][value='#{ part }']", count: 1, message: part
    end
    assert_select "input[type=checkbox][name='setting[wordmark_stays_in][]'][checked]", count: 0

    Setting.current.update!( wordmark_stays_in: [ "gallery" ] )
    get settings_path
    assert_select "input[type=checkbox][name='setting[wordmark_stays_in][]'][checked]", count: 1
    assert_select "input[type=checkbox][name='setting[wordmark_stays_in][]'][value='gallery'][checked]", count: 1
  end

  test "the parts where the word mark leads back to the part itself can be changed and cleared, and other settings leave them alone" do
    sign_in_as( users( :one ) )

    patch settings_path, params: { setting: { wordmark_stays_in: [ "", "journal", "gallery", "nowhere" ] } }
    assert_redirected_to settings_path
    assert_equal [ "journal", "gallery" ], Setting.current.wordmark_stays_in

    patch settings_path, params: { setting: { twitter_visible: "1" } }
    assert_equal [ "journal", "gallery" ], Setting.current.wordmark_stays_in

    patch settings_path, params: { setting: { wordmark_stays_in: [ "" ] } }
    assert_equal [], Setting.current.wordmark_stays_in
  end

  test "the settings page offers the part about Karl and every other part of the site for the navigation to close by itself in, all but the part about Karl ticked" do
    sign_in_as( users( :one ) )
    get settings_path

    assert_response :success
    # the map's stays
    Setting::NAV_PARTS.each do |part|
      assert_select "input[type=checkbox][name='setting[nav_closes_itself_in][]'][value='#{ part }']", count: part == "map" ? 0 : 1, message: part
    end
    assert_select "input[type=checkbox][name='setting[nav_closes_itself_in][]'][checked]", count: Setting::PARTS.size - 1
    assert_select "input[type=checkbox][name='setting[nav_closes_itself_in][]'][value='about'][checked]", count: 0
  end

  test "the parts where the navigation closes by itself can be changed and cleared, and other settings leave them alone" do
    sign_in_as( users( :one ) )

    patch settings_path, params: { setting: { nav_closes_itself_in: [ "", "about", "gallery", "nowhere" ] } }
    assert_redirected_to settings_path
    assert_equal [ "about", "gallery" ], Setting.current.nav_closes_itself_in

    patch settings_path, params: { setting: { twitter_visible: "1" } }
    assert_equal [ "about", "gallery" ], Setting.current.nav_closes_itself_in

    patch settings_path, params: { setting: { nav_closes_itself_in: [ "" ] } }
    assert_equal [], Setting.current.nav_closes_itself_in
  end
end

#	settings_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
