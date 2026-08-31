require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "photo_tag hands a photograph to the squircle controller" do
    assert_includes photo_tag( "/photo.jpg", class: "album_photo" ), 'data-controller="squircle-clip"'
  end

  test "photo_tag adds to the controllers a photograph already has, and doesn't replace them" do
    html = photo_tag( "/photo.jpg", data: { controller: "dwell-tracker", dwell_tracker_photo_id_value: 3 } )

    assert_includes html, 'data-controller="dwell-tracker squircle-clip"'
    assert_includes html, 'data-dwell-tracker-photo-id-value="3"'
  end

  test "photo_tag keeps the other options of the image" do
    html = photo_tag( "/photo.jpg", class: "album_photo", draggable: false, data: { squircle_clip_radius_value: 10 } )

    assert_includes html, 'class="album_photo"'
    assert_includes html, 'draggable="false"'
    assert_includes html, 'data-squircle-clip-radius-value="10"'
  end

  test "current_part names the part of the site a page is in, and nothing for a page that is in none of them" do
    {
      [ "articles", "index" ] => "journal",
      [ "albums", "index" ] => "gallery", [ "albums", "show" ] => "gallery", [ "prints", "show" ] => "gallery", [ "photos", "edit" ] => "gallery", [ "passages", "new" ] => "gallery",
      [ "pages", "listen" ] => "records", [ "pages", "watch" ] => "videos", [ "pages", "code" ] => "code", [ "pages", "map" ] => "map",
      [ "pages", "gettoknowandcontact" ] => nil, [ "pages", "search" ] => nil, [ "settings", "edit" ] => nil, [ "messages", "index" ] => nil, [ "errors", "show" ] => nil
    }.each do |( controller_value, action_value ), part|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      if part
        assert_equal part, current_part, "#{ controller_value }##{ action_value }"
      else
        assert_nil current_part, "#{ controller_value }##{ action_value }"
      end
    end
  end

  test "wordmark_destination leads to the front of the site, except in a part the back end has set so, and every part that can be set has a front of its own" do
    pages = {
      "journal" => [ "articles", "index", read_path ], "gallery" => [ "albums", "index", see_path ], "records" => [ "pages", "listen", listen_path ],
      "videos" => [ "pages", "watch", watch_path ], "code" => [ "pages", "code", code_path ], "map" => [ "pages", "map", map_path ]
    }
    assert_equal Setting::PARTS.sort, pages.keys.sort

    pages.each do |part, ( controller_value, action_value, front )|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      Setting.current.update!( wordmark_stays_in: [] )
      assert_equal root_path, wordmark_destination, "#{ part }, not set"
      Setting.current.update!( wordmark_stays_in: [ part ] )
      assert_equal front, wordmark_destination, "#{ part }, set"
      Setting.current.update!( wordmark_stays_in: Setting::PARTS - [ part ] )
      assert_equal root_path, wordmark_destination, "#{ part }, every other part set"
    end
  end

  test "the front of the site, and a page of no part, lead the word mark to the front of the site, whatever is set" do
    Setting.current.update!( wordmark_stays_in: Setting::PARTS )
    define_singleton_method( :controller_name ) { "pages" }
    define_singleton_method( :action_name ) { "gettoknowandcontact" }

    assert_equal root_path, wordmark_destination
  end

  test "nav_closes_itself? is as the back end has set the part a page is in, the part about Karl being the one that is not set to begin with" do
    pages = {
      "about" => [ "pages", "gettoknowandcontact" ], "journal" => [ "articles", "index" ], "gallery" => [ "albums", "index" ], "records" => [ "pages", "listen" ],
      "videos" => [ "pages", "watch" ], "code" => [ "pages", "code" ], "map" => [ "pages", "map" ]
    }
    assert_equal Setting::NAV_PARTS.sort, pages.keys.sort

    pages.each do |part, ( controller_value, action_value )|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      Setting.current.update!( nav_closes_itself_in: Setting::PARTS )
      assert_equal part != "about", nav_closes_itself?, "#{ part }, as it begins"
      Setting.current.update!( nav_closes_itself_in: [] )
      assert_not nav_closes_itself?, "#{ part }, none set"
      Setting.current.update!( nav_closes_itself_in: [ part ] )
      assert nav_closes_itself?, "#{ part }, set"
      Setting.current.update!( nav_closes_itself_in: Setting::NAV_PARTS - [ part ] )
      assert_not nav_closes_itself?, "#{ part }, every other part set"
    end
  end

  test "a page of none of the parts closes the navigation by itself, whatever is set" do
    Setting.current.update!( nav_closes_itself_in: [] )

    [ [ "pages", "search" ], [ "settings", "edit" ], [ "errors", "show" ] ].each do |controller_value, action_value|
      define_singleton_method( :controller_name ) { controller_value }
      define_singleton_method( :action_name ) { action_value }

      assert nav_closes_itself?, "#{ controller_value }##{ action_value }"
    end
  end
end

#	application_helper_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
