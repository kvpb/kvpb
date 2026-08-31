# The strokes that the characters of a fake error page are made of, in the order one writes them, for the easter egg to take the old ones away and bring the new ones in (ErrorRewrite), as Metal Gear Solid 3 turns 'Ocelot is dead'
# into 'Time paradox' (Karl, 2026-12-25: "The timer of the transformation of the letters is the same as the one of that of 'Ocelot is dead' into 'Time paradox' in MGS3."). Its rule, read on every frame of it: a character changes in
# five equal steps; at each, the old one loses a stroke, from its first, and the new one gets one, so as to get its last at the last step, both by degrees, from the step's first moment to its last. An I has three strokes, its top, its
# stem and its bottom, an O four, and the same letter is always taken apart, and written, the same way
#
# A stroke by itself, faded out beside one that stays, would leave a hairline between the two. So what is drawn is not the strokes but the character at each step: with its first stroke, with its first two, and so on to the whole of it,
# each state fading into the next, where what they share does not change. A state is the character cut along the outline given here, and the whole one, which needs none, is not given
class Strokes
  STEPS = 5        # the steps a character changes in
  ABOVE = -18.727  # the top of the box that Arial gives a character, against that of a digit, in hundredths of the character's size: 90.527 above the line, for 71.8

  # The new ones, in pixels of the font, whose characters are 8 across and stand on the seventh from the top: what there is of the character after each of its strokes but the last
  WRITTEN = {
    "I" => [ "-1 -1, 9 -1, 9 1.5, 5.5 1.5, 5 1, 3 1, 2.5 1.5, -1 1.5", "-1 -1, 9 -1, 9 5.5, 5.5 5.5, 5 6, 3 6, 2.5 5.5, -1 5.5" ],
    "a" => [
      "-1 -1, 5.5 -1, 5.5 0.5, 5 1, 4 1, 3.5 1.5, 3.5 2.5, 2.5 3, 2.5 3.5, 2 4, 2 5, 2.5 5.5, 2.5 9, -1 9",
      "-1 -1, 9 -1, 9 9, 4.5 9, 4.5 5.5, 5 5, 5 4, 4.5 3.5, 2.5 3.5, 2 4, 2 5, 2.5 5.5, 2.5 9, -1 9"
    ],
    "m" => [ "-1 -1, 2.5 -1, 2.5 0.5, 2 1, 2 4, 2.5 4.5, 2.5 9, -1 9", "-1 -1, 4.5 -1, 4.5 0.5, 5 1, 5 4, 4.5 4.5, 4.5 9, -1 9" ],
    "E" => [ "-1 -1, 2 -1, 2 1, 2.5 1.5, 9 1.5, 9 5.5, 2.5 5.5, 2 6, 2 9, -1 9", "-1 -1, 9 -1, 9 5.5, 2.5 5.5, 2 6, 2 9, -1 9" ],
    "r" => [
      "-1 -1, 2 -1, 2 1, 2.5 1.5, 2.5 3.5, 2 4, 2 5, 2.5 5.5, 2.5 9, -1 9",
      "-1 -1, 6.5 -1, 6.5 0.5, 6 1, 5 1, 4.5 1.5, 2.5 1.5, 2.5 3.5, 2 4, 2 5, 2.5 5.5, 2.5 9, -1 9",
      "-1 -1, 9 -1, 9 4.5, 5.5 4.5, 5 5, 3 5, 2.5 5.5, 2.5 9, -1 9"
    ],
    "o" => [
      "-1 0.5, 0.5 0.5, 1 1, 2 1, 2.5 1.5, 2.5 5.5, 2 6, 1 6, 0.5 6.5, -1 6.5",
      "-1 -1, 6.5 -1, 6.5 0.5, 6 1, 5 1, 4.5 1.5, 2.5 1.5, 2.5 5.5, 2 6, 1 6, 0.5 6.5, -1 6.5",
      "-1 -1, 9 -1, 9 6.5, 6.5 6.5, 6 6, 5 6, 4.5 5.5, 2.5 5.5, 2 6, 1 6, 0.5 6.5, -1 6.5"
    ],
    "オ" => [
      "-1 0.5, 3.5 0.5, 4 1, 5 1, 5.5 0.5, 9 0.5, 9 2.5, 5.5 2.5, 5 2, 4 2, 3.5 2.5, -1 2.5",
      "-1 -1, 9 -1, 9 9, 3.5 9, 3.5 4.5, 4 4, 4 3, 3.5 2.5, -1 2.5"
    ],
    "ナ" => [ "-1 1.5, 2.5 1.5, 3 2, 4 2, 4.5 1.5, 9 1.5, 9 3.5, 4.5 3.5, 4 3, 3 3, 2.5 3.5, -1 3.5" ],
    "ハ" => [ "-1 2.5, 2 2.5, 2 9, -1 9" ],
    "エ" => [ "-1 -1, 9 -1, 9 2.5, 4.5 2.5, 4 2, 3 2, 2.5 2.5, -1 2.5", "-1 -1, 9 -1, 9 5.5, 4.5 5.5, 4 6, 3 6, 2.5 5.5, -1 5.5" ],
    "ラ" => [ "-1 -1, 9 -1, 9 1.5, -1 1.5" ],
    "ダ" => [
      "-1 -0.5, 2.5 -0.5, 2.5 0.5, 2 1, 2 2, 2.5 2.5, 1.5 3.5, 1.5 4.5, -1 4.5",
      "-1 -0.5, 9 -0.5, 9 9, -1 9, -1 5.5, 3.5 5.5, 3.5 4.5, 4.5 3.5, 4.5 2.5, 2.5 2.5, 1.5 3.5, 1.5 4.5, -1 4.5"
    ]
  }.freeze

  # The old ones, the digits of the number and the letters of 'code', in hundredths of their size, from the left of the character and the top of a digit, which stands 71.8 above the line: what is left of the character after each of its
  # strokes but the last
  ERASED = {
    "0" => [ "5 -6, 27 20, 27 52, 5 78, 80 78, 80 -6", "27 20, 49 -6, 80 -6, 80 85, 0 85, 5 78, 27 52", "27 52, 49 78, 49 85, 5 85, 5 78" ],
    "1" => [ "25.6 -10, 70 -10, 70 90, 20 90, 20 32, 23 25, 25.6 20.2" ],
    "2" => [ "-5 24, 70 24, 70 90, -5 90", "-5 59, 23.4 59, 27 56, 70 56, 70 90, -5 90" ],
    "3" => [ "-5 25, 20 25, 28 20, 70 20, 70 90, -5 90", "-5 47, 70 47, 70 90, -5 90" ],
    "4" => [
      "31.1 -10, 80 -10, 80 90, -5 90, -5 45.4, 14.8 45.4, 18 43, 28.5 43, 28.5 33, 31.1 24",
      "31.1 -10, 60 -10, 60 41, 47 43, 44.5 45.4, 44.5 57.4, 47 60, 60 62, 60 90, 28 90, 28 60, 31.1 57.4, 31.1 45.4, 28.5 43, 28.5 33, 31.1 24"
    ],
    "5" => [ "-5 14, 23.4 14, 26 17, 70 17, 70 90, -5 90", "26 17, 70 17, 70 90, -5 90, -5 46, 16 43, 17.7 39.6, 21.4 26, 25 20" ],
    "6" => [
      "-5 -11, 28 22, 70 22, 70 90, -5 90",
      "23 22, 70 22, 70 90, -6 90, 21.5 56, 24 51, 24 43, 22.2 38.6, 19.2 31, 21 26.5",
      "23 22, 75 22, 75 100, 36.5 55, 26 55, 24 51, 24 43, 22.2 38.6, 19.2 31, 21 26.5"
    ],
    "7" => [ "-5 17, 29 17, 35.3 13.9, 70 13.9, 70 90, -5 90" ],
    "8" => [ "27 -10, 70 -10, 70 90, -5 90, -5 33, 27 33", "-5 33, 70 33, 70 90, -5 90", "-5 33, 27 33, 27 90, -5 90" ],
    "9" => [
      "-4 -10, 20 16, 30 16, 33 28, 34.6 31.5, 36.6 42, 35.4 44, 33.5 47.5, 30 50.5, -5 50.5, -5 90, 70 90, 70 -10",
      "33 16.5, 58 -10, 70 -10, 70 90, -5 90, -5 50.5, 30 50.5, 33.5 47.5, 35.4 44, 36.6 42, 34.6 31.5, 33 28",
      "34.6 55, 58 82, 58 90, -5 90, -5 50.5, 30 50.5"
    ],
    "c" => [ "0 6, 28 46, 0 86, 70 86, 70 6", "28 46, 0 86, 0 95, 70 95, 70 46" ],
    "o" => [ "0 3, 31 46, 0 89, 70 89, 70 3", "31 46, 62 3, 75 3, 75 95, 0 95, 0 89", "31 46, 62 89, 62 95, 0 95, 0 89" ],
    "d" => [ "36 -10, 80 -10, 80 90, 40.4 90, 40.4 69, 41 66, 41 24, 38.5 19, 36 16" ],
    "e" => [ "-2 4, 22 38, 35.5 38, 38 41.4, 60 41.4, 60 52.3, 24 52.3, -2 86, 80 90, 80 -5", "24 52.3, -2 86, -2 95, 80 95, 80 52.3" ],
    "C" => [ "3 -10, 38 36, 3 82, 90 82, 90 -10", "38 36, 3 82, 90 82, 90 36" ],
    "コ" => [ "0 45, 69 45, 72 55, 72 67, 69 80, 0 80" ],
    "ド" => [ "40 -20, 110 -20, 110 90, 40 90, 40 36, 38.1 33.4, 38.1 19.9, 40 17", "50 -30, 110 -30, 110 16, 50 16" ]
  }.freeze

  # The states that the old character goes through, from the first step on: each with the step it comes in at, counted from 0, and the outline to cut a copy of the character along
  def self.erase( character )
    outlines = ERASED.fetch( character, [] )
    outlines.each_with_index.map { |outline, place| [ place, trace( outline, 100, ABOVE ) ] }
  end

  # And those of the new one, so that the whole of it, which is no state of its own, comes in at the last step
  def self.write( character )
    outlines = WRITTEN.fetch( character, [] )
    outlines.each_with_index.map { |outline, place| [ STEPS - 1 - outlines.size + place, trace( outline, 8 ) ] }
  end

  # an outline as the stylesheet wants it, in ems, from the top left of the character's box: size is how many of its units make one, and top where that box begins
  def self.trace( outline, size, top = 0 )
    points = outline.split( ", " ).map do |point|
      x, y = point.split.map( &:to_f )
      "#{ ( x / size ).round( 4 ) }em #{ ( ( y - top ) / size ).round( 4 ) }em"
    end
    "polygon( #{ points.join( ", " ) } )"
  end
  private_class_method :trace
end

#	strokes.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
