require "test_helper"

# Announcement bars (Karl, 2026-12-21): bars of running text over the whole of the background, turned through -15 degrees, the direction they run in alternating, set in the layout's slot by a page that asks for them — the front page does, to try them —, and never in the gallery.
# What is seen of them is the stylesheet's; what is tested is what it stands on
# They are drawn, now, on a canvas, by announcement_bars_controller.js (Karl, 2026-12-26); the tests of the straight version are kept with its code, commented out
class AnnouncementBarsTest < ActionDispatch::IntegrationTest
  # test "the front page, which tries them, has a pattern of bars, the direction they run in alternating from one to the next, each saying the announcements over and over" do
  #   get root_path

  #   assert_response :success
  #   assert_select "#announcement_bars[aria-hidden='true']", count: 1
  #   assert_select "#announcement_bars .announcement_bar", count: ApplicationHelper::ANNOUNCEMENT_BARS
  #   assert_select "#announcement_bars .announcement_bar[data-direction='left']", count: ApplicationHelper::ANNOUNCEMENT_BARS / 2
  #   assert_select "#announcement_bars .announcement_bar[data-direction='right']", count: ApplicationHelper::ANNOUNCEMENT_BARS / 2
  #   assert_select "#announcement_bars .announcement_bar:first-child[data-direction='left']", count: 1
  #   assert_select "#announcement_bars .announcement_bar:nth-child(2)[data-direction='right']", count: 1
  #   assert_select "#announcement_bars .announcement_bar:first-child .announcement_run", count: 2
  #   assert_select "#announcement_bars .announcement_bar:first-child .announcement_run:first-child .announcement_text", count: ApplicationHelper::ANNOUNCEMENT_REPEATS
  #   # assert_select "#announcement_bars .announcement_text", text: "announcement"
  #   # assert_select "#announcement_bars .announcement_text", text: "annonce"
  #   # assert_select "#announcement_bars .announcement_text", text: "Ankündigung"
  #   assert_select "#announcement_bars .announcement_text", text: "Karl Vincent Pierre Bertin"
  #   # assert_select "#announcement_bars .announcement_text", text: "カール・ビンセント・ピエール・ベルティン"
  #   assert_select "#announcement_bars .announcement_text", text: "カール・ヴァンサン・ピエール・ベルタン"
  #   assert_select "#announcement_bars .announcement_text", text: "Karl Thomas George West"
  #   assert_select "#announcement_bars .announcement_text", text: "カール・トーマス・ジョージ・ウェスト"
  # end

  test "the front page has the canvas its bars are drawn on, which is told what they say, in order, and where each of them begins, at the beginning of a name" do
    get root_path

    assert_response :success
    assert_select "canvas#announcement_lines[aria-hidden='true'][data-controller='announcement-bars']:not( [hidden] )", count: 1
    assert_equal ApplicationHelper::ANNOUNCEMENT_NAMES, told( :texts )
    assert_equal [ 0 ] * ApplicationHelper::ANNOUNCEMENT_BARS, told( :starts )
  end

  test "the straight version is in no page, and its stylesheet's rules are comments" do
    sign_in_as( users( :one ) )
    sheet = Rails.root.join( "app/assets/stylesheets/announcement_bars.css" ).read

    [ root_path, map_path ].each do |path|
      get path
      assert_select "#announcement_lines", count: 1
      assert_select "#announcement_bars, .announcement_bar, .announcement_text", count: 0
    end
    assert_includes sheet, "#announcement_bars .announcement_track{"
    assert_no_match( /announcement_(bars|bar|track|run|text)\b/, sheet.gsub( %r{/\*.*?\*/}m, "" ) )
  end

  test "the drawing is given its size, its pace, its slant and its color by the stylesheet, at the depth and over the room of the background, and none in print" do
    sheet = Rails.root.join( "app/assets/stylesheets/announcement_bars.css" ).read.gsub( %r{/\*.*?\*/}m, "" )
    rule = sheet[ /^#announcement_lines\{([^}]*)\}/, 1 ]

    [ "--announcement_pace: 0.07", "--announcement_slant: -15deg", "position: fixed", "inset: 0", "z-index: -2", "font-weight: 900", "font-size: clamp( 6rem, 16vmin, 12rem )", "line-height: 1.05", "color: var( --color-emblem )" ].each { |declaration| assert_includes rule, "\t#{ declaration };" }
    assert_match( /@media print\{\s*#announcement_lines\{\s*display: none;/, sheet )
  end

  test "the emblem and the text of the bars are of one color: by day the faint gray, as the emblem was, and by night the text's, 8% of the way from the background to the text" do
    style = Rails.root.join( "app/assets/stylesheets/style.css" ).read.gsub( %r{/\*.*?\*/}m, "" )
    colors = style.scan( /\{([^{}]*--color-emblem:[^{}]*)\}/ ).map { |( block )| %w[ fg bg faint emblem ].index_with { |name| block[ /--color-#{ name }: rgb\( (\d+), \1, \1 \);/, 1 ].to_i } }

    assert_match( /^#backdrop\{[^}]*\tbackground-color: var\( --color-emblem \);/, style )
    assert_equal 6, colors.size
    colors.each do |color|
      by_day = color[ "fg" ] < color[ "bg" ]
      assert_equal by_day ? color[ "faint" ] : ( color[ "bg" ] + 0.08 * ( color[ "fg" ] - color[ "bg" ] ) ).round, color[ "emblem" ], color.inspect
    end
    assert_equal [ 210, 230 ], colors.select { |color| color[ "fg" ] < color[ "bg" ] }.pluck( "emblem" ).sort
  end

  # Karl, 2026-12-26: "It's a single SVG, man." "Just automatically resize and color the SVG accordingly."
  test "the emblem is its SVG alone, as it was drawn: its ink is what is opaque in it less what is light, its silhouette all that is opaque, at the same size and in the same place" do
    rules = { "style" => /^#backdrop\{([^}]*)\}/, "announcement_bars" => /^html:has\( #announcement_lines \)::before\{([^}]*)\}/ }.map { |sheet, rule| Rails.root.join( "app/assets/stylesheets/#{ sheet }.css" ).read.gsub( %r{/\*.*?\*/}m, "" )[ rule, 1 ] }
    values = ->( name ) { rules.map { |rule| rule.scan( /mask-#{ name }: ([^;]+);/ ).flatten.uniq } }

    assert_equal [ [ "url(karlsemblem.svg), url(karlsemblem.svg)" ], [ "url(karlsemblem.svg)" ] ], values.call( "image" )
    assert_equal [ [ "alpha, luminance" ], [ "alpha" ] ], values.call( "mode" )
    assert_equal [ [ "subtract" ], [] ], values.call( "composite" )
    %w[ repeat size position ].each { |name| assert_equal 1, values.call( name ).uniq.size, name }
    # a filter over the whole of the artwork is what Safari drew in blocks: the one the PNG was drawn with is a comment
    assert_no_match( /mask-invert/, Rails.root.join( "app/assets/images/karlsemblem.svg" ).read.gsub( /<!--.*?-->/m, "" ) )
  end

  test "the bars are in the layout's slot, after the backdrop and before the navigation" do
    get root_path

    html = response.body
    assert html.index( 'id="backdrop"' ) < html.index( 'id="announcement_lines"' )
    # assert html.index( 'id="backdrop"' ) < html.index( 'id="announcement_bars"' )
    # assert html.index( 'id="announcement_bars"' ) < html.index( 'id="nav_wrapper"' )
    assert html.index( 'id="announcement_lines"' ) < html.index( 'id="nav_wrapper"' )
  end

  # test "every bar tells how long its run is, in ems, from what it says, so that all go at one pace whatever it says" do
  #   get root_path

  #   # texts = [ "Karl Vincent Pierre Bertin", "カール・ビンセント・ピエール・ベルティン", "Karl Thomas George West", "カール・トーマス・ジョージ・ウェスト" ]
  #   texts = [ "Karl Vincent Pierre Bertin", "カール・ヴァンサン・ピエール・ベルタン", "Karl Thomas George West", "カール・トーマス・ジョージ・ウェスト" ]
  #   assert_select "#announcement_bars .announcement_track[style*='--announcement_run: ']", count: ApplicationHelper::ANNOUNCEMENT_BARS
  #   runs = css_select( "#announcement_bars .announcement_track" ).map { |track| track[ "style" ][ /--announcement_run: ([\d.]+)/, 1 ].to_f }
  #   ApplicationHelper::ANNOUNCEMENT_BARS.times do |bar|
  #     assert_in_delta ApplicationController.helpers.announcement_run_em( texts.rotate( bar ) ), runs[ bar ], 0.05, "bar #{ bar }"
  #   end
  #   assert runs.all? { |run| run.positive? }
  # end

  test "the stylesheet of the bars is one of the page's" do
    get root_path

    assert_select "link[rel='stylesheet'][href*='announcement_bars']", count: 1
  end

  test "the gallery has none, whoever is looking at it" do
    sign_in_as( users( :one ) )

    get see_path

    assert_response :success
    assert_select "#announcement_bars, #announcement_lines", count: 0
    assert_select "link[rel='stylesheet'][href*='announcement_bars']", count: 1
  end

  test "a part has them behind it once the back end has set it so, the map to begin with, and the gallery never" do
    sign_in_as( users( :one ) )
    get code_path
    assert_select "#announcement_lines", count: 0

    get map_path
    assert_select "#announcement_lines", count: 1

    Setting.current.update!( announcements_in: [] )
    get map_path
    assert_select "#announcement_lines", count: 0

    Setting.current.update!( announcements_in: %w[ code gallery map ] )
    assert_equal %w[ code map ], Setting.current.announcements_in

    get code_path
    assert_select "#announcement_lines", count: 1
    # assert_select "#announcement_bars .announcement_text", text: "Karl Vincent Pierre Bertin"
    assert_includes told( :texts ), "Karl Vincent Pierre Bertin"
    assert_select "#rain", count: 0

    get map_path
    assert_select "#announcement_lines", count: 1

    get read_path
    assert_select "#announcement_lines", count: 0

    get see_path
    assert_select "#announcement_lines", count: 0
  end

  test "behind the map, each of Karl's names is followed by a word in the writing it is in, and nowhere else" do
    sign_in_as( users( :one ) )
    Setting.current.update!( announcements_in: %w[ code map ] )
    names = [ "Karl Vincent Pierre Bertin", "カール・ヴァンサン・ピエール・ベルタン", "Karl Thomas George West", "カール・トーマス・ジョージ・ウェスト" ]

    get map_path
    japanese = Rails.public_path.join( "fonts/hiragino-sans-w9-ideograms.woff" ).exist? ? "世界中で" : " worldwide"
    texts = [ "Karl Vincent Pierre Bertin worldwide", "カール・ヴァンサン・ピエール・ベルタン#{ japanese }", "Karl Thomas George West worldwide", "カール・トーマス・ジョージ・ウェスト#{ japanese }" ]
    assert_equal texts, told( :texts )
    assert_select "header, #wordmark, title", text: /worldwide|世界中で/i, count: 0

    starts = told( :starts )
    assert_equal ApplicationHelper::ANNOUNCEMENT_BARS, starts.size
    assert starts.uniq.size > 8, "the bars begin at different places"
    assert starts.all? { |start| start.between?( 0, ApplicationController.helpers.announcement_run_em( texts ) / ApplicationHelper::ANNOUNCEMENT_REPEATS + 1 ) }

    get code_path
    assert_equal names, told( :texts )
    assert told( :starts ).all?( &:zero? )

    get root_path
    assert_equal names, told( :texts )
    assert told( :starts ).all?( &:zero? )
  end

  test "every ideogram the bars may say is in the range of the file made for them" do
    ranges = Rails.root.join( "app/assets/stylesheets/announcement_bars.css" ).read[ /^\s*unicode-range: (.+);/, 1 ].scan( /U\+(\h+)/ ).flatten.map( &:hex )
    said = ApplicationHelper::ANNOUNCEMENT_ENDINGS.values.flat_map( &:values ) + Setting::ANNOUNCEMENT_PARTS.flat_map { |part| ManualTranslation::WORDS.fetch( part, {} ).values }
    assert_equal said.join.scan( /[\u3400-\u9FFF]/ ).uniq.map( &:ord ).sort, ranges.sort
  end

  test "what runs behind a part is Karl's names, or the part's own name in every language, once each" do
    sign_in_as( users( :one ) )
    Setting.current.update!( announcements_in: %w[ code map ], choices: { announcements: "part" } )

    get map_path
    # assert_equal %w[ map carte Karte 地図 ], css_select( "#announcement_bars .announcement_bar:first-child .announcement_run:first-child .announcement_text" ).map( &:text ).uniq
    assert_equal %w[ map carte Karte 地図 ], told( :texts )

    get code_path
    # assert_equal %w[ code コード ], css_select( "#announcement_bars .announcement_bar:first-child .announcement_run:first-child .announcement_text" ).map( &:text ).uniq
    assert_equal %w[ code コード ], told( :texts )
  end

  private

  # what the page tells the drawing: what the bars say, or where each of them begins
  def told( what )
    JSON.parse( css_select( "#announcement_lines" ).first[ "data-announcement-bars-#{ what }-value" ] )
  end
end

#	announcement_bars_test.rb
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
