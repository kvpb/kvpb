require "test_helper"

# Day or night is told by daylight.js: by the light switch where it has been used, else by the sun, where the visitor is or, while their browser doesn't say, by their clock (Karl, 2026-12-23)
class DaylightTest < ActionDispatch::IntegrationTest
  # the gallery sends a visitor away for as long as it holds nothing
  setup { Album.create!( title: "One", published_at: 1.day.ago ) }

  test "every page tells day from night before anything of it is drawn, the error pages too" do
    [ root_path, see_path, "/404" ].each do |path|
      get path

      # a script that is deferred, or a module, would run once the page has been drawn in the other appearance
      assert_select "head > script[src*='/daylight-']:not([defer]):not([async]):not([type])", count: 1
      head = response.body[ /<head>.*?<\/head>/m ]
      assert_operator head.index( "/daylight-" ), :<, head.index( "rel=\"stylesheet\"" ), path
    end
  end

  test "the hours that pass and the light switch's choice are followed on every page, on a fake error page too, which doesn't display the switch" do
    [ [ see_path, 1 ], [ "/404", 0 ] ].each do |path, switches|
      get path

      assert_select "body[data-controller~='sunset-theme']:not([data-sunset-theme-ignore-switch-value])", { count: 1 }, path
      assert_select "#theme_toggle", { count: switches }, path
    end
  end
end

#	daylight_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
