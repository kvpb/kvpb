require "test_helper"

# The type of navigation a page is given — navigation_contents-first, navigation_drawer, navigation_original — is made in the browser, by the stylesheet and nav_drawer_controller.js, and chosen part by part,
# in ApplicationHelper::NAVIGATION_TYPES. What is tested here is what the body says of it, which is what they read: its class, whether the drawer's controller is on it, and the type that controller is told.
# Signed in, since an empty gallery or journal sends a visitor home
class NavigationTypesTest < ActionDispatch::IntegrationTest
  def with_navigation_types( types )
    kept = ApplicationHelper::NAVIGATION_TYPES
    ApplicationHelper.send( :remove_const, :NAVIGATION_TYPES )
    ApplicationHelper.const_set( :NAVIGATION_TYPES, types.freeze )
    yield
  ensure
    ApplicationHelper.send( :remove_const, :NAVIGATION_TYPES )
    ApplicationHelper.const_set( :NAVIGATION_TYPES, kept )
  end

  # test "the gallery's body is of the type navigation_contents-first, which its controller is told" do — until the evening of 2026-12-21: the table gives it the drawer again; the same, for the part the table gives it to, is the test below
  test "a part the table gives the type navigation_contents-first has a body of that type, which its controller is told, the gallery's alongside" do
    sign_in_as( users( :one ) )

    with_navigation_types( ApplicationHelper::NAVIGATION_TYPES.merge( "gallery" => "contents-first" ) ) do
      get see_path

      assert_response :success
      assert_select "body.navigation_contents-first[data-controller~='nav-drawer'][data-controller~='gallery-theme'][data-nav-drawer-type-value='contents-first']", count: 1
    end
  end

  # test "the body of every part, the gallery's included, is of the type navigation_drawer, as the table has it" do — the gallery, from the evening of 2026-12-21, having none
  # test "the body of every part but the gallery's is of the type navigation_drawer, as the table has it" do — the journal, from 2026-12-25, having a bar
  # test "the body of every part but the gallery's and the journal's is of the type navigation_drawer, as the table has it" do — the map, from that evening, having a navigation that stays
  test "the body of every part but the gallery's, the journal's and the map's is of the type navigation_drawer, as the table has it" do
    sign_in_as( users( :one ) )

    # [ root_path, read_path, listen_path, watch_path, code_path, map_path ].each do |path|
    # [ root_path, listen_path, watch_path, code_path, map_path ].each do |path|
    [ root_path, listen_path, watch_path, code_path ].each do |path|
      get path

      assert_response :success, path
      assert_select "body.navigation_drawer[data-controller~='nav-drawer'][data-nav-drawer-type-value='drawer']", count: 1
    end
  end

  test "the map's navigation stays: no drawer closes it, nor is a page that is reloaded drawn with it closed" do
    sign_in_as( users( :one ) )

    get map_path
    assert_response :success
    assert_select "body.navigation_original", count: 1
    assert_select "body[data-controller~='nav-drawer']", count: 0
    assert_select "#nav_wrapper nav #map", minimum: 1
    assert_select "body > script", text: /nav_closed/, count: 0

    get root_path
    assert_select "body > script", text: /nav_closed/, count: 1
  end

  #   test "the gallery, which the table gives no navigation, has a body of the type navigation_none, and neither the navigation nor the drawer's controller: its header holds the word mark, its footer the light switch and the notice of copyright" do
  #     sign_in_as( users( :one ) )
  #
  #     get see_path
  #
  #     assert_response :success
  #     assert_select "body.navigation_none[data-controller~='sunset-theme'][data-controller~='gallery-theme']", count: 1
  #     assert_select "body[data-controller~='nav-drawer']", count: 0
  #     assert_select "#nav_wrapper", count: 0
  #     assert_select "a#read, a#see, a#search", count: 0
  #     assert_select "body > header#page_header > a > #wordmark", count: 1
  #     assert_select "main > footer#page_footer > #theme_toggle[role='switch']", count: 1
  #     assert_select "main > footer#page_footer > #copyright_notice_block[data-controller='notice-fit']", count: 1
  #     assert_select "#wordmark, #theme_toggle, #copyright_notice_block", count: 3
  #   end
  #
  #   test "any part the table gives the type navigation_none has the same header and footer, and a part that has a navigation has neither" do
  #     sign_in_as( users( :one ) )
  #
  #     with_navigation_types( ApplicationHelper::NAVIGATION_TYPES.merge( "journal" => "none" ) ) do
  #       get read_path
  #
  #       assert_response :success
  #       assert_select "body.navigation_none", count: 1
  #       assert_select "#nav_wrapper", count: 0
  #       assert_select "body > header#page_header > a > #wordmark", count: 1
  #       assert_select "main > footer#page_footer > #theme_toggle", count: 1
  #     end
  #
  #     get read_path
  #
  #     assert_select "body.navigation_drawer", count: 1
  #     assert_select "#nav_wrapper > nav > a > #wordmark", count: 1
  #     assert_select "header#page_header, footer#page_footer", count: 0
  #   end

  test "the gallery, which the table gives no navigation, has a body of the type navigation_none, which floats as the contents-first type does, and the floating layer without a nav in it: its header holds the word mark, its footer the light switch and the notice of copyright" do
    sign_in_as( users( :one ) )

    get see_path

    assert_response :success
    assert_select "body.navigation_none.navigation_contents-first[data-controller~='sunset-theme'][data-controller~='gallery-theme'][data-controller~='nav-drawer'][data-nav-drawer-type-value='none']", count: 1
    assert_select "#nav_wrapper[data-controller~='cursor-hint']", count: 1
    assert_select "#nav_wrapper[data-controller~='search-overlay']", count: 0
    assert_select "#nav_wrapper nav", count: 0
    assert_select "a#read, a#see, a#search", count: 0
    assert_select "#nav_wrapper > header#page_header > a > #wordmark", count: 1
    assert_select "#nav_wrapper > footer#page_footer > #theme_toggle[role='switch']", count: 1
    assert_select "#nav_wrapper > footer#page_footer > #copyright_notice_block[data-controller='notice-fit']", count: 1
    assert_select "#wordmark, #theme_toggle, #copyright_notice_block", count: 3
  end

  test "any part the table gives the type navigation_none has the same layer, header and footer, and a part that has a navigation has neither" do
    sign_in_as( users( :one ) )

    with_navigation_types( ApplicationHelper::NAVIGATION_TYPES.merge( "journal" => "none" ) ) do
      get read_path

      assert_response :success
      assert_select "body.navigation_none[data-controller~='nav-drawer']", count: 1
      assert_select "#nav_wrapper nav", count: 0
      assert_select "#nav_wrapper > header#page_header > a > #wordmark", count: 1
      assert_select "#nav_wrapper > footer#page_footer > #theme_toggle", count: 1
    end

    # get read_path
    get code_path

    assert_select "body.navigation_drawer", count: 1
    assert_select "#nav_wrapper > nav > a > #wordmark", count: 1
    assert_select "header#page_header, footer#page_footer", count: 0
  end

  test "the journal has a bar: the parts of the site in one line under the header, the search, and Karl's places elsewhere, on the layer that floats" do
    get read_path

    assert_select "body.navigation_bar.navigation_contents-first[data-nav-drawer-type-value='bar']", count: 1
    assert_select "nav#bar[data-controller='bar'] > ul", count: 1
    assert_select "nav#bar li", count: Setting::PARTS.length + 2
    assert_select "nav#bar a[aria-current='page'][href='#{ read_path }']", text: "journal", count: 1
    assert_select "nav#bar span.section_empty", text: "gallery"
    assert_select "nav#bar a[href='#{ search_path }']", text: "search"
    assert_select "nav#bar a[href='https://github.com/kvpb']", text: "GitHub"
    assert_select "#nav_wrapper > header#page_header > a > #wordmark", count: 1
    assert_select "#nav_wrapper > footer#page_footer > #theme_toggle", count: 1
    assert_select "#nav_wrapper > nav", count: 0
  end

  test "the bar's news are the latest titles, once, or twice for them to run without an end, the second time for the eyes alone" do
    get read_path
    assert_select "#news", count: 0

    Setting.current.update!( choices: { journal_news: "still" } )
    get read_path
    assert_select "#news.still ul", count: 1
    assert_select "#news.still a", text: "A published article"

    Setting.current.update!( choices: { journal_news: "running" } )
    get read_path
    assert_select "#news.running ul", count: 2
    assert_select "#news.running ul[aria-hidden='true'][inert]", count: 1
  end

  test "the menu, the drawer's and the bar's, leaves out the parts the back end has it not show" do
    get read_path
    assert_select "nav#bar li", text: "videos", count: 1

    Setting.current.update!( parts_shown: Setting::PARTS - %w[ videos ] )

    get read_path
    assert_select "nav#bar li", text: "videos", count: 0
    assert_select "nav#bar li", text: "records", count: 1
    get root_path
    assert_select "#nav_wrapper #watch", count: 0
    assert_select "#nav_wrapper #listen", minimum: 1
  end

  test "a part given the type navigation_original has no controller of the drawer's on its body" do
    sign_in_as( users( :one ) )

    with_navigation_types( ApplicationHelper::NAVIGATION_TYPES.merge( "journal" => "original" ) ) do
      get read_path

      assert_response :success
      assert_select "body.navigation_original[data-controller~='sunset-theme']", count: 1
      assert_select "body[data-controller~='nav-drawer']", count: 0
    end
  end

  test "the map of the years is a navigation of its own type, navigation_site-map, which the gallery alone has" do
    sign_in_as( users( :one ) )
    Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )

    get see_path
    assert_select "#year_map.year_map.navigation_site-map", count: 1

    [ root_path, read_path ].each do |path|
      get path
      assert_select ".navigation_site-map", count: 0
    end
  end

  test "the stylesheet of the type navigation_none is one of the page's" do
    sign_in_as( users( :one ) )

    get see_path

    assert_select "link[rel='stylesheet'][href*='navigation_none']", count: 1
  end

  test "the stylesheet of the type navigation_contents-first is one of the page's" do
    sign_in_as( users( :one ) )

    get see_path

    assert_select "link[rel='stylesheet'][href*='navigation_contents-first']", count: 1
  end
end

#	navigation_types_test.rb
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
