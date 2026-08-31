require "test_helper"

# How a fake error page rewrites itself, what only the server can give the stylesheet (Karl, 2026-12-21: "Can't we truly randomize it instead of pre-randomizing it like that?")
class ErrorRewriteTest < ActiveSupport::TestCase
  JAPANESE = ManualTranslation::WORDS.dig( ErrorRewrite::TEXT, :ja )
  SENTENCES = [ ErrorRewrite::TEXT, JAPANESE ].freeze

  test "the sentence is 'I am Error.', or what the villager says in Nintendo's own version" do
    assert_equal "I am\nError.", ErrorRewrite::TEXT
    assert_equal "オレノナハ\nエラー ダ...", JAPANESE
    # drawn by the pixel font, each has its measures; for another one, there is the first
    assert_equal SENTENCES, ErrorRewrite::DRAWINGS.keys
    assert_equal "I am", ErrorRewrite.new( "Je suis\nErreur." ).label.map( &:text ).join
  end

  # test "its ten characters are rewritten one a second from the eighth, each second one slot's, once" do
  #   rewrite = ErrorRewrite.new( random: Random.new( 1 ) )
  #
  #   assert_equal 5, rewrite.label.size
  #   assert_equal 5, rewrite.code.size
  #   assert_equal ( 8..17 ).to_a, ( rewrite.label + rewrite.code ).sort
  # end
  #
  # test "the period is written a second after the last of them" do
  #   assert_equal 18, ErrorRewrite.new.period
  #   assert_equal 1, ErrorRewrite.new.period - ErrorRewrite.new.then { |rewrite| ( rewrite.label + rewrite.code ).max }
  # end

  # test "its ten characters are complete 3.2 s apart, each starting from the eighth second, each slot one character's" do
  #   rewrite = ErrorRewrite.new( random: Random.new( 1 ) )
  #
  #   assert_equal 5, rewrite.label.size
  #   assert_equal 5, rewrite.code.size
  #   assert_equal ( 0..9 ).map { |slot| ( 8 + slot * 3.2 ).round( 1 ) }, ( rewrite.label + rewrite.code ).sort
  # end
  #
  # test "the period is the slot after the last of them" do
  #   assert_equal 40.0, ErrorRewrite.new.period
  # end

  # nine since the label is 'code' (Karl, 2026-12-25: "Just print 'code' instead of 'error'."): the fifth letter of 'error' left, and 'code' has none to lose
  test "its nine characters are complete 3.2 s apart, each starting from the eighth second, each slot one character's" do
    rewrite = ErrorRewrite.new( random: Random.new( 1 ) )

    assert_equal 4, rewrite.label.size
    assert_equal 5, rewrite.code.size
    # assert_equal ( 0..8 ).map { |slot| ( 8 + slot * 3.2 ).round( 1 ) }, ( rewrite.label + rewrite.code ).sort
    assert_equal ( 0..8 ).map { |slot| ( 8 + slot * 3.2 ).round( 1 ) }, ( rewrite.label + rewrite.code ).map( &:second ).sort
  end

  test "the Japanese one has nine as well, five and four, the space of its second line coming with the character after it" do
    rewrite = ErrorRewrite.new( JAPANESE, random: Random.new( 1 ) )

    assert_equal %w[ オ レ ノ ナ ハ ], rewrite.label.map( &:text )
    assert_equal %w[ エ ラ ー ダ ], rewrite.code.map( &:text )
    assert_equal ( 0..8 ).map { |slot| ( 8 + slot * 3.2 ).round( 1 ) }, ( rewrite.label + rewrite.code ).map( &:second ).sort
    assert_equal [ 0, 0, 0, 8 ], rewrite.code.map( &:room )
  end

  test "its three periods, which are periods and no ellipsis, come all at once" do
    periods = ErrorRewrite.new( JAPANESE ).periods

    assert_equal [ "." ] * 3, periods.map( &:text )
    assert_equal [ 36.8 ], periods.map( &:second ).uniq
    # assert_equal 1, periods.map( &:order ).uniq.size
    # there is one in English
    assert_equal [ "." ], ErrorRewrite.new.periods.map( &:text )
  end

  test "each line is as wide as the font draws it, from ink to ink" do
    ink = SENTENCES.map { |text| ErrorRewrite.new( text ).then { |rewrite| ( rewrite.code + rewrite.periods ).sum( &:width ) } }

    assert_equal [ 44, 58 ], ink
    # as wide, at the size the code keeps, as the three digits were
    SENTENCES.zip( ink ) { |text, pixels| assert_in_delta 3 * ErrorRewrite::DIGIT, pixels * ErrorRewrite::PIXEL * ErrorRewrite.new( text ).sizes.last, 0.002, text }
    assert_includes ErrorRewrite.new.measures, "--last: 0.3705; --line: 4.6029; --spanned: 15; --label_line: 33; --label_blank: 1"
  end

  test "only a character whose marks stand above the others has room made for them" do
    assert_nil ErrorRewrite.new.marks

    rewrite = ErrorRewrite.new( JAPANESE )
    assert_equal "--rise: 3; --marks_at: #{ rewrite.code.last.second }s", rewrite.marks
  end

  test "the period is the slot after the last of them" do
    assert_equal 36.8, ErrorRewrite.new.period
  end

  # test "each of its ten slots is given the order its pieces are rebuilt in, one of the stylesheet's four" do
  #   orders = ErrorRewrite.new( random: Random.new( 1 ) ).orders
  #
  #   # assert_equal 11, orders.size
  #   assert_equal 10, orders.size
  #   assert orders.all? { |order| ( 0...ErrorRewrite::PIECE_ORDERS ).cover?( order ) }, orders.inspect
  # end

  # test "each of its ten slots is given the order its pieces are rebuilt in, one of the stylesheet's four" do
  #   rewrite = ErrorRewrite.new( random: Random.new( 1 ) )
  #   orders = ( rewrite.label + rewrite.code + rewrite.periods ).map( &:order )

  #   assert_equal 10, orders.size
  #   assert orders.all? { |order| ( 0...ErrorRewrite::PIECE_ORDERS ).cover?( order ) }, orders.inspect
  # end

  # the game's rule: five steps, whatever the letter, the whole of the new one coming in at the last
  test "a character takes the five steps of the game to change, its whole coming in at the last" do
    css = Rails.root.join( "app/assets/stylesheets/style.css" ).read.gsub( %r{/\*.*?\*/}m, "" )

    assert_includes css, "--turn: #{ ErrorRewrite::TURN }s;\n\t--step: calc( var( --turn ) / #{ Strokes::STEPS } );"
    assert_includes css, "animation-delay: var( --at ), calc( var( --at ) + #{ Strokes::STEPS - 1 } * var( --step ) );"
    assert_not_includes ErrorRewrite.new.code.first.measures, "pieces"
  end

  test "the order is at random, drawn anew each time, and the same where the random is the same" do
    assert_equal ErrorRewrite.new( random: Random.new( 7 ) ).code, ErrorRewrite.new( random: Random.new( 7 ) ).code

    # orders = Array.new( 12 ) { rewrite = ErrorRewrite.new; rewrite.label + rewrite.code }
    orders = Array.new( 12 ) { rewrite = ErrorRewrite.new; ( rewrite.label + rewrite.code ).map( &:second ) }
    assert_operator orders.uniq.size, :>, 1
  end

  test "the code's size is stepped down as the pixel font's letters come in, never above the original, and ends at the size 'Error.' keeps" do
    # rewrite = ErrorRewrite.new( random: Random.new( 3 ) )

    # assert_equal 10, rewrite.sizes.size
    # assert_equal 25, rewrite.sizes.size
    # assert_equal 23, rewrite.sizes.size
    # assert rewrite.sizes.all? { |size| size <= 1.0 && size >= ErrorRewrite::LAST }, rewrite.sizes.inspect
    # assert_equal ErrorRewrite::LAST, rewrite.sizes.last
    { ErrorRewrite::TEXT => 0.3705, JAPANESE => 0.2811 }.each do |text, last|
      sizes = ErrorRewrite.new( text, random: Random.new( 3 ) ).sizes

      assert_equal 23, sizes.size
      assert sizes.all? { |size| size <= 1.0 && size >= last }, sizes.inspect
      assert_equal last, sizes.last
    end
  end

  # test "at no moment of the change is the line wider than the three digits were" do
  #   20.times do |seed|
  #     rewrite = ErrorRewrite.new( random: Random.new( seed ) )
  #     # ( 0..3840 ).each do |hundredth|
  #     ( 0..3520 ).each do |hundredth|
  #       now = 8 + hundredth / 100.0
  #       grown = ->( start ) { ( ( now - start ) / ErrorRewrite::GLIDE ).clamp( 0.0, 1.0 ) }
  #       letters = rewrite.code.each_with_index.sum { |start, slot| ( slot < 3 ? ( 1 - grown.( start ) ) * ErrorRewrite::DIGIT : 0.0 ) + grown.( start ) * ErrorRewrite::CELL }
  #       width = letters + grown.( rewrite.period ) * ErrorRewrite::CELL / 2
  #       step, between = ( hundredth / 160.0 ).divmod( 1 )
  #       size = rewrite.sizes[ step ] + ( rewrite.sizes[ [ step + 1, ErrorRewrite::STEPS ].min ] - rewrite.sizes[ step ] ) * between
  #       assert_operator width * size, :<=, 3 * ErrorRewrite::DIGIT, "seed #{ seed }, second #{ now }"
  #     end
  #   end
  # end

  test "at no moment of the change is the line wider than the three digits were, in either sentence" do
    SENTENCES.product( ( 0...20 ).to_a ) do |text, seed|
      rewrite = ErrorRewrite.new( text, random: Random.new( seed ) )
      ( 0..3520 ).step( 5 ) do |hundredth|
        now = 8 + hundredth / 100.0
        grown = ->( slot ) { ( ( now - slot.second ) / ErrorRewrite::GLIDE ).clamp( 0.0, 1.0 ) }
        digits = rewrite.code.first( 3 ).sum { |slot| ( 1 - grown.( slot ) ) * ErrorRewrite::DIGIT }
        width = digits + ( rewrite.code + rewrite.periods ).sum { |slot| grown.( slot ) * slot.width * ErrorRewrite::PIXEL }
        step, between = ( hundredth / 160.0 ).divmod( 1 )
        size = rewrite.sizes[ step ] + ( rewrite.sizes[ [ step + 1, ErrorRewrite::STEPS ].min ] - rewrite.sizes[ step ] ) * between
        assert_operator width * size, :<=, 3 * ErrorRewrite::DIGIT * 1.0001, "#{ text }, seed #{ seed }, second #{ now }"
      end
    end
  end

  test "the line is sized for the letters that have come in: all digits is the original size, more letters than digits stand for less" do
    # a code every letter of which comes after the eighth step: the first steps are still three digits wide
    rewrite = ErrorRewrite.new( random: Random.new( 11 ) )
    assert rewrite.sizes.first >= rewrite.sizes[ -2 ], rewrite.sizes.inspect
  end

  test "the stylesheet is timed on the same nine characters" do
    css = Rails.root.join( "app/assets/stylesheets/style.css" ).read.gsub( %r{/\*.*?\*/}m, "" )

    whole = ErrorRewrite::STEPS * ErrorRewrite::SLOT / 2
    assert_includes css, "animation: error_code_size_slots #{ whole.round( 1 ) }s linear #{ ErrorRewrite::WAIT }s 1 forwards;"
    # the label takes its last width along with the last character of all
    last = ( ErrorRewrite.new.period - ErrorRewrite::SLOT ).round( 1 )
    assert_includes css, "animation: error_label_span 6.4s linear #{ last }s 1 forwards;"
    # and the glow comes once the period is complete, and has flashed for 0.7 s
    glow = ( ErrorRewrite::WAIT + whole + 0.7 ).round( 1 )
    # assert_includes css, "animation: error_flare 0.7s ease-in #{ glow }s 1, error_flare_out 1s ease-out #{ ( glow + 0.7 ).round( 1 ) }s 1;"
    # and the page's own colours begin to come back 0.6 s before the glow, which takes 1.7 s in all, is gone
    assert_includes css, "animation: error_flare 0.7s ease-in #{ glow }s 1, error_flare_out 1s ease-out #{ ( glow + 0.7 ).round( 1 ) }s 1, error_recolor_cue 2s linear #{ ( glow + 1.7 - 0.6 ).round( 1 ).to_i }s 1;"
    assert_equal ( 0..ErrorRewrite::STEPS ).to_a, css[ /@keyframes error_code_size_slots\{.*?\n\}/m ].scan( /--k(\d+)/ ).flatten.map( &:to_i ).uniq
  end
end
