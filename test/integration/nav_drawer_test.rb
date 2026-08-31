require "test_helper"

# The navigation's drawer is made in the browser — nav_drawer_controller.js and the stylesheet — so what is tested here is what it stands on: its controller on the body of
# every page that has a navigation, and the parts of the page it moves and watches, where it looks for them. Signed in, since an empty gallery or journal sends a visitor home
class NavDrawerTest < ActionDispatch::IntegrationTest
  test "every page that has the navigation carries the drawer's controller on its body" do
    sign_in_as( users( :one ) )

    [ root_path, see_path, read_path ].each do |path|
      get path

      assert_select "body[data-controller~='nav-drawer']", count: 1
    end
  end

  test "the gallery's body keeps the controllers it had, the drawer's alongside them" do
    sign_in_as( users( :one ) )

    get see_path

    assert_select "body[data-controller~='sunset-theme'][data-controller~='gallery-theme'][data-controller~='nav-drawer']", count: 1
  end

  test "what the drawer moves, and what it watches, are where it looks for them" do
    sign_in_as( users( :one ) )

    get see_path

    assert_select "#nav_wrapper > nav > a > #wordmark", count: 1
    assert_select "#nav_wrapper > nav > #theme_toggle[role='switch']", count: 1
    assert_select "#nav_wrapper > nav > #copyright_notice_block", count: 1
    assert_select "#nav_wrapper > nav > a#search", count: 1
    assert_select "#nav_wrapper > nav > hr", minimum: 1
    assert_select "main #section_header", count: 1
  end

  test "the notice of copyright is fitted by a controller of its own, which condenses the line of Karl's name to the longest of the others" do
    sign_in_as( users( :one ) )

    get see_path

    assert_select "#nav_wrapper > nav > #copyright_notice_block[data-controller='notice-fit']", count: 1
    assert_select "#copyright_notice_block > span.copyright_notice", count: 4
    assert_select "#copyright_notice_block > span#copyright_notice_0", count: 1
  end
end

#	nav_drawer_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
