require "test_helper"

# The one action, called directly with every status it is ever asked for: the five Rails itself raises on
# its own, and one more nobody does — 503 — standing in for the easter egg's own real point, that any three
# digits reach this the same way (ErrorsControllerRoutingTest, below, covers reaching it for real instead)
class ErrorsControllerTest < ActionController::TestCase
  tests ErrorsController

  [ 400, 404, 406, 422, 500, 503 ].each do |status|
    test "status #{ status } renders and only its own number" do
      get :show, params: { status: status }

      assert_response status
      assert_select "#error_code", text: status.to_s
      assert_select "#wordmark", count: 1
      assert_select "a[href='#{ root_path }'] > #wordmark", count: 1
      assert_select "#section_header", count: 0
      assert_select "#theme_toggle", count: 0
      # assert_select "#copyright_notice_block[data-controller='notice-fit']", count: 1
      assert_select "#copyright_notice_block", count: 1
      assert_select "#copyright_notice_block[data-controller]", count: 0
      assert_select "#copyright_notice_block > span.copyright_notice", count: 4
      assert_select "footer#signature", count: 1
      assert_select "body[data-controller~='nav-drawer']", count: 0
    end
  end

  test "a status reached directly is the fake one: its frame says so, and its code carries its own three digits for the rewriting" do
    get :show, params: { status: 403 }

    assert_select "#error_code_frame.error_fake", count: 1
    assert_select "#error_code", text: "403"
    # assert_equal "--d0: '4'; --d1: '0'; --d2: '3'", css_select( "#error_code" ).first[ "style" ]
    style = css_select( "#error_code" ).first[ "style" ]
    assert style.start_with?( "--d0: '4'; --d1: '0'; --d2: '3'; --k0: " ), style
    # assert_equal ( 0..9 ).map { |step| "--k#{ step }" }, style.scan( /--k\d/ )
    # assert_equal ( 0..24 ).map { |step| "--k#{ step }" }, style.scan( /--k\d+/ )
    assert_equal ( 0..22 ).map { |step| "--k#{ step }" }, style.scan( /--k\d+/ )
    # each of its two lines is five slots, one to a character, the real words kept beside them
    # assert_select "#error_label > span.error_real", text: "error", count: 1
    # assert_select "#error_label > span.error_rewrite[aria-hidden='true'] > span.c", count: 5
    # the label's are four, the letters of 'code' and the characters of 'I am'
    assert_select "#error_label > span.error_real", text: "code", count: 1
    assert_select "#error_label > span.error_rewrite[aria-hidden='true'] > span.c", count: 4
    # the label's letters have spaces of their own between them, the last one closing with the slot that ends empty
    # assert_select "#error_label > span.error_rewrite > span.gap", count: 4
    # assert_equal css_select( "#error_label .c" ).last[ "style" ][ /--at: [\d.]+s/ ], css_select( "#error_label .gap_last" ).first[ "style" ]
    # and none closes any more, nor opens, the letters being as many before as after
    assert_select "#error_label > span.error_rewrite > span.gap", count: 3
    assert_select "#error_label .gap_last, #error_label .gap_opening", count: 0
    assert_select "#error_code .gap", count: 0
    assert_select "#error_code > span.error_real", text: "403", count: 1
    # assert_select "#error_code > span.error_rewrite[aria-hidden='true'] > span.c", count: 5
    assert_select "#error_code > span.error_rewrite[aria-hidden='true'] > span.c", count: 6
    # each slot has its second, one a second from the eighth at random among the ten letters, and the period, the sixth of the code, the eighteenth
    # label = css_select( "#error_label .c" ).map { |slot| slot[ "style" ][ /--at: (\d+)s/, 1 ].to_i }
    # code = css_select( "#error_code .c" ).map { |slot| slot[ "style" ][ /--at: (\d+)s/, 1 ].to_i }
    # assert_equal ( 8..17 ).to_a, ( label + code.first( 5 ) ).sort
    # assert_equal 18, code.last
    # each slot starts at its second, a slot of 3.2 s apart from the eighth, at random among the ten letters, and the period, the sixth of the code, after them
    label = css_select( "#error_label .c" ).map { |slot| slot[ "style" ][ /--at: ([\d.]+)s/, 1 ].to_f }
    code = css_select( "#error_code .c" ).map { |slot| slot[ "style" ][ /--at: ([\d.]+)s/, 1 ].to_f }
    # assert_equal ( 0..9 ).map { |slot| ( 8 + slot * 3.2 ).round( 1 ) }, ( label + code.first( 5 ) ).sort
    # assert_equal 40.0, code.last
    assert_equal ( 0..8 ).map { |slot| ( 8 + slot * 3.2 ).round( 1 ) }, ( label + code.first( 5 ) ).sort
    assert_equal 36.8, code.last
    # # and the order its pieces are rebuilt in (2026-12-22), one of the stylesheet's four
    # css_select( "#error_code_frame .c" ).each { |slot| assert_match( /--pieces: error_pieces_[0-3]/, slot[ "style" ] ) }
    # and what its character goes through, stroke by stroke (2026-12-25), but its whole: a 4 has three strokes, a 0 four and a 3 three, an E three, an r and an o four, a period one
    states = ->( line, name ) { css_select( "#{ line } .c" ).map { |slot| slot.css( "> .#{ name }" ).size } }
    assert_equal [ 2, 3, 2, 0, 0, 0 ], states.( "#error_code", "state_old" )
    assert_equal [ 2, 3, 3, 3, 3, 0 ], states.( "#error_code", "state_new" )
    # a c has three strokes, an o four, a d two, an e three; an I three, the space none, an a and an m three
    assert_equal [ 2, 3, 1, 2 ], states.( "#error_label", "state_old" )
    assert_equal [ 2, 0, 2, 2 ], states.( "#error_label", "state_new" )
    assert_select "#error_code .c3 > .state_new[style^='--nth: 1; --outline: polygon( ']", count: 1
    # nothing of a template's own comments is ever printed into the page (an ERB comment that holds a %> ends there)
    assert_not_includes response.body, "%>"
    assert_not_includes response.body, "<%"
  end

  test "a real error's code, the number itself and not the word above it, links to MDN's page for the status, in en-US, and opens in a tab of its own" do
    @request.set_header( "action_dispatch.exception", StandardError.new( "a real one" ) )

    get :show, params: { status: 404 }

    assert_select "#error_code > a[href='https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/404'][hreflang='en-US'][target='_blank'][rel='noopener']", text: "404", count: 1
    assert_select "#error_label a", count: 0
    assert_select "#error_code_frame a", count: 1
  end

  # test "the link to MDN is in French or German for a browser set to it" do
  test "the link to MDN is in French, German or Japanese for a browser set to it" do
    # { "fr-FR,fr;q=0.9" => [ "fr", "fr-FR" ], "de-AT" => [ "de", "de-DE" ], "es-ES" => [ "en-US", "en-US" ] }.each do |wished, ( folder, tag )|
    { "fr-FR,fr;q=0.9" => [ "fr", "fr-FR" ], "de-AT" => [ "de", "de-DE" ], "ja" => [ "ja", "ja-JP" ], "es-ES" => [ "en-US", "en-US" ] }.each do |wished, ( folder, tag )|
      @request.set_header( "action_dispatch.exception", StandardError.new( "a real one" ) )
      @request.headers[ "Accept-Language" ] = wished

      get :show, params: { status: 404 }

      assert_select "#error_code > a[href='https://developer.mozilla.org/#{ folder }/docs/Web/HTTP/Reference/Status/404'][hreflang='#{ tag }']", count: 1
    end
  end

  test "a fake error's code links nowhere: it is rewritten instead" do
    get :show, params: { status: 403 }

    assert_select "#error_code a", count: 0
    assert_select "#error_code_frame a", count: 0
  end

  test "the page of a code that is no error is its number and nothing else: it is not rewritten, not recoloured, and it links nowhere" do
    { 100 => 200, 200 => 200, 204 => 200, 304 => 200 }.each do |code, answered|
      get :show, params: { status: code }

      assert_response answered
      assert_select "#error_code", text: code.to_s
      assert_select "#error_label > .error_real", text: "code", count: 1
      assert_select "#error_code_frame.error_fake, .error_rewrite, #error_code_frame a, #error_code[style]", count: 0
      assert_select "body.error_page:not([data-controller])", count: 1
    end
  end

  test "a Japanese guest's turns into Nintendo's own line, whose three periods come all at once" do
    @request.headers[ "Accept-Language" ] = "ja"

    get :show, params: { status: 404 }

    become = ->( line ) { css_select( "#{ line } .c" ).map { |slot| slot[ "style" ][ /--to: '(.)'/, 1 ] } }
    assert_equal %w[ オ レ ノ ナ ハ ], become.( "#error_label" )
    assert_equal %w[ エ ラ ー ダ . . . ], become.( "#error_code" )
    # they are three periods, in one second, after the nine others
    seconds = css_select( "#error_code .c" ).map { |slot| slot[ "style" ][ /--at: ([\d.]+)s/, 1 ].to_f }
    assert_equal [ 36.8 ] * 3, seconds.last( 3 )
    assert_not_includes response.body, "…"
    # the marks of the ダ have their room made from the second it comes in, and the line is told to be Japanese, for the font
    assert_select "#error_code.error_marks[lang='ja'][style*='--marks_at: #{ seconds[ 3 ] }s']", count: 1
    assert_select "#error_code > .error_real", text: "404", count: 1
  end

  test "every other guest's turns into 'I am Error.'" do
    %w[ en fr de es ].each do |language|
      @request.headers[ "Accept-Language" ] = language

      get :show, params: { status: 404 }

      assert_equal "I am", css_select( "#error_label .c" ).map { |slot| slot[ "style" ][ /--to: '(.)'/, 1 ] }.join
      assert_equal "Error.", css_select( "#error_code .c" ).map { |slot| slot[ "style" ][ /--to: '(.)'/, 1 ] }.join
      assert_select "#error_code.error_marks, #error_code[lang]", count: 0
      # the space alone does not flash
      assert_equal [ " " ], css_select( ".c_blank" ).map { |slot| slot[ "style" ][ /--to: '(.)'/, 1 ] }
    end
  end

  test "only the fake one takes the colours of an ordinary page afterwards, those the web app had just before it" do
    get :show, params: { status: 403 }

    assert_select "body.error_page[data-controller='sunset-theme error-recolor'][data-action='animationstart->error-recolor#transformed']", count: 1
    # nothing on it leaves the light switch's choice aside any more
    assert_select "[data-sunset-theme-ignore-switch-value]", count: 0
    assert_select "#theme_toggle", count: 0
  end

  test "the shadow of 'I am Error.' turns gray along with the rest of the page: the body alone changes it, in the second the rest takes" do
    rules = Rails.root.join( "app/assets/stylesheets/style.css" ).read.gsub( %r{/\*.*?\*/}m, "" ).scan( /([^{}]+)\{([^{}]*)\}/ ).map { |selector, declarations| [ selector.squish, declarations ] }
    recolored = rules.select { |selector, _| selector == "body.error_page.error_recolored" }.map( &:last ).join
    second = rules.select { |selector, _| selector.include?( "error_recoloring" ) }.map( &:last ).join

    # assert_match( /background-color 1s ease-in-out/, second )
    # assert_match( /animation: error_shadow_turn 1s ease-in-out forwards;/, recolored )
    # the two take the two seconds, at a constant rate, that the logo's colours take at the end of Metal Gear Solid 4: Guns Of The Patriots
    assert_match( /background-color 2s linear/, second )
    assert_match( /animation: error_shadow_turn 2s linear forwards;/, recolored )
    # changed by every element for itself, it stayed black in Chrome, by night, until the rest was done; set at once, it was for a frame, in Firefox, the very gray of the ground
    assert_no_match( /--error_shadow/, second )
    assert_no_match( /--error_shadow/, recolored )
  end

  test "the letters follow their line, which alone changes colour" do
    rules = Rails.root.join( "app/assets/stylesheets/style.css" ).read.gsub( %r{/\*.*?\*/}m, "" ).scan( /([^{}]+)\{([^{}]*)\}/ ).map { |selector, declarations| [ selector.squish, declarations.squish ] }

    letters = rules.find { |selector, _| selector.start_with?( "body.error_page.error_recoloring :is( #error_label, #error_code ) *," ) }
    assert_equal "transition: none !important;", letters&.last
  end

  test "the colours come back at the stylesheet's cue, which the script waits for, and take as long as it says" do
    css = Rails.root.join( "app/assets/stylesheets/style.css" ).read.gsub( %r{/\*.*?\*/}m, "" )
    script = Rails.root.join( "app/javascript/controllers/error_recolor_controller.js" ).read.gsub( %r{^\s*//.*$}, "" )

    assert_match( /@keyframes error_recolor_cue\{/, css )
    assert_includes script, %(event.animationName !== "error_recolor_cue")
    assert_equal 1000 * css[ /error_recolor_cue ([\d.]+)s linear/, 1 ].to_i, script[ /default: (\d+)/, 1 ].to_i
  end

  test "a real error keeps the grey page" do
    @request.set_header( "action_dispatch.exception", StandardError.new( "a real one" ) )

    get :show, params: { status: 404 }

    assert_select "body.error_page", count: 1
    assert_select "body[data-controller]", count: 0
    # and no light switch either: no error page displays it, fake or real
    assert_select "#theme_toggle", count: 0
    # it reads daylight.js all the same, which the page a visitor goes on to from it, without a reload, needs
    assert_select "head > script[src*='/daylight-']", count: 1
  end

  # test "a real error, one Rails itself raised, is not the fake one: nothing rewrites it" do
  test "a real error is not the fake one: nothing rewrites it" do
    @request.set_header( "action_dispatch.exception", StandardError.new( "a real one" ) )

    get :show, params: { status: 404 }

    assert_select "#error_code_frame", count: 1
    assert_select "#error_code_frame.error_fake", count: 0
    assert_select "#error_code", text: "404"
    assert_select "#error_code[style]", count: 0
    # assert_select ".error_real, .error_rewrite", count: 0
    # the word is read there, and seen in its letters, as on a fake page, but none of them has a second to change at
    assert_select ".error_rewrite", count: 0
    assert_select "#error_label > span.error_real", text: "code", count: 1
    assert_select "#error_label > span.error_letters > span.c", count: 4
    assert_not_includes css_select( "#error_label" ).to_s, "--at"
  end
end

# config.exceptions_app only replaces Rails' own interactive diagnostics page once
# action_dispatch.show_detailed_exceptions is false, which development and, deliberately, this very
# test environment (so a real exception's full backtrace still shows by default) both leave true — so
# it is switched off just here, once, for exactly the one request each of these makes, to prove the
# wiring itself (routes.rb, config.exceptions_app, the errors/ layout) actually reaches ErrorsController
class ErrorsControllerRoutingTest < ActionDispatch::IntegrationTest
  def without_detailed_exceptions
    key = "action_dispatch.show_detailed_exceptions"
    old = Rails.application.env_config[ key ]
    Rails.application.env_config[ key ] = false
    yield
  ensure
    Rails.application.env_config[ key ] = old
  end

  test "a route nothing matches gets the site's own 404, not Rails' default one" do
    without_detailed_exceptions { get "/this-page-was-never-a-real-one" }

    assert_response :not_found
    assert_select "#error_code", text: "404"
    assert_select "nav a#read"
    # a real one is not the fake one's, which is rewritten
    assert_select "#error_code_frame.error_fake", count: 0
  end

  test "an old browser is turned away to its own page, not turned away again once it gets there" do
    without_detailed_exceptions do
      get "/", headers: { "User-Agent" => "Mozilla/5.0 (Windows NT 5.1) AppleWebKit/533.4 (KHTML, like Gecko) Chrome/5.0.375.99 Safari/533.4" }
    end

    assert_response :not_acceptable
    assert_select "#error_code", text: "406"
  end

  test "kvpb.fr/404, typed directly, reaches this page too — nothing behind it has to actually be broken" do
    get "/404"

    assert_response :not_found
    assert_select "#error_code", text: "404"
    # and it is the fake one, the easter egg's: this is where its rewriting is
    assert_select "#error_code_frame.error_fake", count: 1
  end

  test "kvpb.fr/503, a status nothing here ever really raises, reaches it all the same — the easter egg" do
    get "/503"

    assert_response 503
    assert_select "#error_code", text: "503"
  end

  # assert_response itself checks the response's status against Rack::Utils::HTTP_STATUS_CODES — the exact
  # gap this route's own comment explains for 510 — so it, too, has no idea 510 is real; the response itself
  # answers 510 regardless, read here off response.status directly instead
  test "kvpb.fr/510 reaches it too — real per the IANA registry, missing from the Rack gem's own list" do
    get "/510"
    assert_equal 510, response.status
    assert_select "#error_code", text: "510"
  end

  test "kvpb.fr/418 doesn't reach it — retired by the registry, same as 306, MDN's own page for it notwithstanding" do
    without_detailed_exceptions { get "/418" }

    assert_response :not_found
    assert_select "#error_code", text: "404"
  end

  test "kvpb.fr/499 isn't a status HTTP itself defines, so it isn't this page — it's a genuine 404 instead" do
    without_detailed_exceptions { get "/499" }

    assert_response :not_found
    assert_select "#error_code", text: "404"
  end

  # test "kvpb.fr/200 is a real status, but not an error one, so it isn't this page either" do
  #   without_detailed_exceptions { get "/200" }
  #
  #   assert_response :not_found
  #   assert_select "#error_code", text: "404"
  # end

  # it was so while the pages were the errors' own: they are those of HTTP's status codes (Karl, 2026-12-25: "The 'I am Error.' easter egg must be triggered only on the fake HTTP response pages with true counterparts in these ranges.",
  # 400 to 599)
  test "every real status has its page, and only an error's turns into 'I am Error.'" do
    HttpStatusRegistry::FALLBACK.each_key do |code|
      get "/#{ code }"

      assert_equal ( code < 400 ? 200 : code ), response.status, code
      assert_select "#error_code", text: code.to_s
      assert_select "#error_code_frame.error_fake", count: ( code < 400 ? 0 : 1 )
      assert_select "title", text: code.to_s
    end
  end

  test "an address that only begins with a status is not its page" do
    without_detailed_exceptions do
      %w[ /404abc /200ok /0404 /99 /600 /104 /306 ].each do |address|
        get address

        assert_response :not_found
        assert_select "#error_code_frame.error_fake", count: 0
        assert_select "#error_code", text: "404"
      end
    end
  end
end

#	errors_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
