# How a fake error page rewrites itself (Karl, 2026-12-21: "Waiting too long on a false error page--only an easter-egg fake error webpage--should slowly rewrite 'error' 'I AM\nERROR'", "Wait maybe 8 seconds, then start
# rewriting it one character per second.", "Write the period after the gradual text replacement.", "Can't we truly randomize it instead of pre-randomizing it like that?"): ten characters, five of the label and the five letters
# of 'Error' that follow the code's digits, are rewritten one a second from the eighth, in an order drawn anew for every page, and the period of 'Error.' is written after them, a second after the last. The stylesheet
# draws it (the 'THE EASTER EGG WITHIN THE EASTER EGG' block of style.css): this is what only the server can give it, the order, a second to each slot, and the font-size of the code's line at each step
#
# 2026-12-22, "time the transformation of the text exactly like the transition of the easter egg from MGS3SE of course": not one a second any more. The game's was timed frame by frame: a character is complete every 3.2 s
# from the eighth, and takes 6.4 s to change, so that two are always changing; the period's slot is the eleventh
#
# 2026-12-25, the label is 'code' ("Just print 'code' instead of 'error'."), which has as many letters as 'I am' has characters: the fifth of 'error' had nothing to become and left. So nine characters are rewritten, from the eighth second still, the period's slot is the tenth, and all of it ends a slot sooner
#
# 2026-12-25, the easter egg is in the guest's language ("Also remember to translate the easter egg itself into Japanese."): 'I am Error.', or, in Japanese, what the villager says in Nintendo's own version of the game, 'オレノナハ / エラー ダ...'
# ("Actually translate the easter egg into Japanese from Nintendo's translation with actual glyphs for the actual Japanese hiragana and katakana UTF-8 characters."). Each has nine characters to rewrite, 4 and 5, 5 and 4, the space of
# 'エラー ダ' coming with its 'ダ', so that both take the same time and the stylesheet's seconds hold for both; then comes what ends it, one period or three, "all at once but not an ellipsis character". The server tells each box what it
# becomes and how wide it is then, which the stylesheet said while there was one sentence
#
# 2026-12-25, a character changes stroke by stroke, by the game's own rule ("The timer of the transformation of the letters is the same as the one of that of 'Ocelot is dead' into 'Time paradox' in MGS3."): Strokes has it. Its pieces, the same four
# for every character, came and went in an order drawn at random until then; a letter's strokes always go, and come, in the order one writes them, and only the order of the characters is drawn
class ErrorRewrite
  TEXT = "I am\nError."    # the sentence, in the two lines the game prints it in, which the stylesheet alone capitalizes; ManualTranslation has the Japanese one
  WAIT = 8                # seconds a fake error page is waited on before the first character is rewritten
  # CHARACTERS = 10       # the characters rewritten gradually: five in the label, five letters in the code
  # LABEL = 4               # the characters of 'I am', which the label becomes
  # CHARACTERS = LABEL + 5  # the characters rewritten gradually: those, and the five letters of 'Error'
  CHARACTERS = 9          # the characters rewritten gradually, whatever the sentence
  DIGIT = 0.55617         # the width of a digit of the code, in ems of the code, in Arial 900: three of them are the width the code fills
  CELL = 0.8183           # the width of a character of the pixel font, in ems of the code: its capitals, 7 pixels of the 8 of its cell, as tall as Arial's digits (0.716)
  PIXEL = CELL / 8        # a pixel of the pixel font, whose cell is 8 of them wide, in ems of the code
  # LAST = 0.3705           # the code's size when it says 'Error': its 44 pixels of ink (five cells and the period's two) fill the width the three digits did
  # PIECE_ORDERS = 4        # the orders a character's pieces can be rebuilt in (2026-12-22): the stylesheet's error_pieces_0 to error_pieces_3
  SLOT = 3.2              # seconds from one character's completion to the next's
  TURN = 6.4              # seconds a character takes to change: two slots
  # GLIDE = TURN / 2        # seconds of its change in which a character widens to its new width, before its new strokes appear
  GLIDE = TURN / 2        # seconds of its change in which a character widens to its new width, ahead of the strokes that need it
  STEPS = ( CHARACTERS + 2 ) * 2  # the half slots from the eighth second to the end of the period's change, at each of which the code's size is set

  # A sentence as the game draws it, in pixels of the font: the blank that the first character of its second line leaves at its left; where its last period ends in its cell; how much of the second line the first one spans, from ink to
  # ink, 'Er' in English ("I say the entire sub-string 'I am' could span the width of the two first characters of 'Error'.") and in Japanese the name, 'エラー', which is the same share of a longer line; how wide the first line is, with its
  # shadow and two more; the blank at its left; its tallest character, and how far the marks of it stand above the others; and the size the code keeps once it says it, its ink, 44 pixels or 58, filling the width the three digits did
  Drawing = Data.define( :blank, :stop, :spanned, :label, :label_blank, :tallest, :rise, :last )
  DRAWINGS = {
    TEXT => Drawing.new( blank: 0, stop: 4, spanned: 15, label: 33, label_blank: 1, tallest: nil, rise: 0, last: 0.3705 ),
    "オレノナハ\nエラー ダ..." => Drawing.new( blank: 1, stop: 3, spanned: 21, label: 41, label_blank: 0, tallest: "ダ", rise: 3, last: 0.2811 )
  }.freeze

  # A character's box: what it becomes and from which second on; then, in pixels of the font, how wide it is, the room left before it, that of a space, what is taken back of the blank at its left, and what is cut off its cell at its right
  # Slot = Data.define( :text, :second, :order, :width, :room, :blank, :cut ) do
  Slot = Data.define( :text, :second, :width, :room, :blank, :cut ) do
    # def initialize( text:, second:, order:, width: 8, room: 0, blank: 0, cut: 0 )
    def initialize( text:, second:, width: 8, room: 0, blank: 0, cut: 0 )
      super
    end

    # as the stylesheet reads it, which takes a box that says nothing more for a character 8 pixels wide with nothing before it and nothing taken from it
    def measures
      # measures = { to: "'#{ text }'", at: "#{ second }s", pieces: "error_pieces_#{ order }" }
      measures = { to: "'#{ text }'", at: "#{ second }s" }
      measures.update( { nw: width }.reject { |_, pixels| pixels == 8 }, { nm: room, nl: blank, cut: cut }.reject { |_, pixels| pixels.zero? } )
      measures.map { |name, value| "--#{ name }: #{ value }" }.join( "; " )
    end
  end

  # # attr_reader :label, :code, :period, :sizes
  # attr_reader :label, :code, :period, :sizes, :orders
  #
  # def initialize( random: Random.new )
  #   # seconds = ( WAIT...( WAIT + CHARACTERS ) ).to_a.shuffle( random: random )
  #   seconds = ( 0...CHARACTERS ).to_a.shuffle( random: random ).map { |slot| second( slot ) }
  #   # @label = seconds.first( 5 )
  #   @label = seconds.first( LABEL )
  #   @code = seconds.last( 5 )
  #   # @period = WAIT + CHARACTERS
  #   @period = second( CHARACTERS )
  #   # @sizes = sizes_for( @code )
  #   @sizes = sizes_for( @code, @period )
  #   # one for each of the ten slots, the label's four, then the code's five and the period, drawn after the seconds so that those are what they were
  #   @orders = Array.new( CHARACTERS + 1 ) { random.rand( PIECE_ORDERS ) }
  # end
  #
  # private
  #
  # def second( slot )
  #   ( WAIT + slot * SLOT ).round( 1 )
  # end

  attr_reader :label, :code, :periods, :period, :sizes

  def initialize( text = TEXT, random: Random.new )
    text = TEXT unless DRAWINGS.key?( text )
    @drawing = DRAWINGS.fetch( text )
    first_line, second_line = text.split( "\n" )
    ending = second_line[ /\.+\z/ ]

    seconds = ( 0...CHARACTERS ).to_a.shuffle( random: random ).map { |slot| second( slot ) }
    @period = second( CHARACTERS )
    # # one for each of the ten slots, the first line's, then the second's and what ends it, drawn after the seconds so that those are what they were
    # orders = Array.new( CHARACTERS + 1 ) { random.rand( PIECE_ORDERS ) }

    # in the first line a space is a character like another, since a letter of the word goes there
    # @label = first_line.chars.map { |character| Slot.new( text: character, second: seconds.shift, order: orders.shift ) }
    @label = first_line.chars.map { |character| Slot.new( text: character, second: seconds.shift ) }
    @code = second_line.delete_suffix( ending ).scan( /( *)(\S)/ ).each_with_index.map do |( spaces, character ), place|
      room, blank = 8 * spaces.size, ( place.zero? ? @drawing.blank : 0 )
      # Slot.new( text: character, second: seconds.shift, order: orders.shift, width: room + 8 - blank, room: room, blank: blank )
      Slot.new( text: character, second: seconds.shift, width: room + 8 - blank, room: room, blank: blank )
    end
    # the periods share a second; the last one's cell ends at its dot, so that the line does
    @periods = Array.new( ending.size ) do |place|
      width = place == ending.size - 1 ? @drawing.stop : 8
      # Slot.new( text: ".", second: @period, order: orders.first, width: width, cut: 8 - width )
      Slot.new( text: ".", second: @period, width: width, cut: 8 - width )
    end
    @sizes = sizes_in_time
  end

  # What the stylesheet needs of the whole sentence: the size the code keeps, how wide the line then is with its shadow, in ems of the code, how much of it the first line spans, how wide that one is, and the blank at its left
  def measures
    { last: @drawing.last, line: ( ( ink + 1 ) * PIXEL ).round( 4 ), spanned: @drawing.spanned, label_line: @drawing.label, label_blank: @drawing.label_blank }.map { |name, value| "--#{ name }: #{ value }" }.join( "; " )
  end

  # The marks that stand above the others, the two of 'ダ': how high, and from which second they need their room. Nothing for a sentence that has none
  def marks
    tallest = @code.find { |slot| slot.text == @drawing.tallest }
    "--rise: #{ @drawing.rise }; --marks_at: #{ tallest.second }s" if tallest
  end

  private

  def second( slot )
    ( WAIT + slot * SLOT ).round( 1 )
  end

  # how wide the second line is, in pixels of the font, from the first ink of it to the last
  def ink
    ( @code + @periods ).sum( &:width )
  end

  # as it was with a step a second:
  # # The font-size of the code, as a share of what it was, at each of the ten steps: as the pixel font's letters, wider than the digits they replace, come in, it is stepped down so that the line never reaches past the width
  # # the three digits filled; at the last step it is the size 'Error.' keeps
  # def sizes_for( code )
  #   base = 3 * DIGIT
  #   Array.new( CHARACTERS ) do |step|
  #     next LAST if step == CHARACTERS - 1
  #
  #     now = WAIT + step
  #     width = ( 0..2 ).count { |slot| code[ slot ] > now } * DIGIT + code.count { |second| second <= now } * CELL
  #     width > base ? ( base / width * 0.985 ).round( 4 ) : 1.0
  #   end
  # end

  # The font-size of the code, as a share of what it was, at the eighth second and at each half slot after it: each letter widens from the digit's width, or from nothing, to the pixel font's over the first half of its change,
  # as the stylesheet's glide does, so the line is then as wide as the sum of where they all are, and is stepped down so that it never reaches past the width the three digits filled; the last is the size 'Error.' keeps.
  # The share kept in hand, 0.97, covers what the line bulges between two steps, its width and its size both changing
  # def sizes_for( code, period )
  #   base = 3 * DIGIT
  #   ( 0..STEPS ).each_with_object( [] ) do |step, sizes|
  #     now = WAIT + step * SLOT / 2
  #     # everything has its new width: the size 'Error.' keeps
  #     next sizes << LAST if step == STEPS || now >= period + GLIDE - 0.001
  #
  #     grown = ->( start ) { ( ( now - start ) / GLIDE ).clamp( 0.0, 1.0 ) }
  #     letters = code.each_with_index.sum { |start, slot| ( slot < 3 ? ( 1 - grown.( start ) ) * DIGIT : 0.0 ) + grown.( start ) * CELL }
  #     width = letters + grown.( period ) * CELL / 2
  #     size = width > base + 0.000001 ? base / width * 0.97 : 1.0
  #     # the first step down from the original size is steeper, or the line would bulge past the digits' width on the way, its width growing while its size has not yet come down
  #     size = [ size, 2 - width / base ].min if sizes.last == 1.0
  #     sizes << size.round( 4 )
  #   end
  # end
  def sizes_in_time
    base = 3 * DIGIT
    before = nil
    ( 0..STEPS ).each_with_object( [] ) do |step, sizes|
      now = WAIT + step * SLOT / 2
      # everything has its new width: the size the sentence keeps
      next sizes << @drawing.last if step == STEPS || now >= @period + GLIDE - 0.001

      grown = ->( start ) { ( ( now - start ) / GLIDE ).clamp( 0.0, 1.0 ) }
      letters = @code.each_with_index.sum { |slot, place| ( place < 3 ? ( 1 - grown.( slot.second ) ) * DIGIT : 0.0 ) + grown.( slot.second ) * slot.width * PIXEL }
      width = letters + grown.( @period ) * @periods.sum( &:width ) * PIXEL
      size = width > base + 0.000001 ? base / width * 0.97 : 1.0
      # the first step down from the original size is steeper, or the line would bulge past the digits' width on the way, its width growing while its size has not yet come down
      size = [ size, 2 - width / base ].min if sizes.last == 1.0
      # halfway between two later ones the line is as wide as the mean of its two widths, at the mean of its two sizes: a character that brings the room of a space with it widens it twice as much as another, and it would bulge there, by a
      # third of a hundredth at most. In English none does, and this changes nothing
      size = [ size, 4 * base * 0.999 / ( before + width ) - sizes.last ].min if before && sizes.last < 1.0 && width > before
      before = width
      sizes << size.round( 4 )
    end
  end
end
