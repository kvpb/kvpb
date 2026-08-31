require "test_helper"

# The cursor that says the shut navigation can be pointed at is made in the browser — cursor_hint_controller.js and the stylesheet — so what is tested here is what it stands on: its controller on the navigation's wrapper
# of every page that has a light switch to fly to, and on no page that has none. Signed in, since an empty gallery or journal sends a visitor home
class CursorHintTest < ActionDispatch::IntegrationTest
  test "every page that has the navigation and its light switch carries the cursor's controller on the navigation's wrapper" do
    sign_in_as( users( :one ) )

    [ root_path, see_path, read_path ].each do |path|
      get path

      assert_select "#nav_wrapper[data-controller~='search-overlay'][data-controller~='cursor-hint']", count: 1
      assert_select "#nav_wrapper #theme_toggle", count: 1
      # the key hint is hidden for now, at his order (Karl, 2026-12-13), its code kept as comments: assert_select "#nav_wrapper > nav > #esc_hint[aria-hidden='true'][style*='esc_hint_up'][style*='esc_hint_down'] > span", count: 2
      assert_select "#esc_hint", count: 0
    end
  end

  test "an error page, which has no light switch, has no cursor either" do
    get "/404"

    assert_response :not_found
    assert_select "#theme_toggle", count: 0
    assert_select "[data-controller~='cursor-hint']", count: 0
    assert_select "#esc_hint", count: 0
  end
end

#	cursor_hint_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
