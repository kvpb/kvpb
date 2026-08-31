# The word above the number of a status code's page: 'code' (Karl, 2026-12-25: "Just print 'code' instead of 'error'."), in the guest's language, as ManualTranslation has it. Whatever the word, "in this case 'code'", it "spans the width of the first character of the code", from the left edge of the number's first digit to its right edge (as Karl had it on 2026-09-27 already), and is as tall as his signature. For any word to be set so, the stylesheet is given the measures of its letters and of that digit: it is the ink of the one that spans the ink of the other, not the blanks a letter leaves at its sides
class StatusLabel
  Letter = Data.define( :glyph, :advance, :before, :after, :under, :above )

  # in ems, from the fonts the site serves, Arial Bold and, for the kana, Hiragino Kaku Gothic Pro W6: how far the letter takes the line, the blank it leaves before it and the one after, what of its ink is under the line and what is above
  LETTERS = {
    "c" => [ 0.5562, 0.0415, 0.0254, 0.0117, 0.5303 ],
    "d" => [ 0.6108, 0.041, 0.0635, 0.0117, 0.7158 ],
    "e" => [ 0.5562, 0.0317, 0.0371, 0.0117, 0.5303 ],
    "o" => [ 0.6108, 0.04, 0.0356, 0.0117, 0.5303 ],
    "C" => [ 0.7222, 0.0474, 0.0513, 0.0122, 0.728 ],
    "コ" => [ 1.0, 0.14, 0.147, 0.012, 0.728 ],
    "ド" => [ 1.0, 0.248, 0.116, 0.045, 0.817 ],
    "ー" => [ 1.0, 0.071, 0.072, -0.314, 0.453 ]
  }.freeze
  # any other letter, should the word ever change: about what these are, so that the page is set all the same
  OTHER_LETTER = [ 0.6, 0.05, 0.05, 0.0117, 0.7158 ].freeze
  # # the two digits the numbers begin with, the statuses that have a page being those from 400 to 599: how far each takes the line, and the blanks before it and after it
  # DIGITS = { "4" => [ 0.55615, 0.01855, 0.02295 ], "5" => [ 0.55615, 0.04443, 0.03027 ] }.freeze
  # the digits the numbers begin with, the codes being those from 100 to 599 (HttpStatusRegistry): how far each takes the line, and the blanks before it and after it
  DIGITS = {
    "1" => [ 0.55615, 0.0791, 0.1626 ],
    "2" => [ 0.55615, 0.0249, 0.05029 ],
    "3" => [ 0.55615, 0.0376, 0.04297 ],
    "4" => [ 0.55615, 0.01855, 0.02295 ],
    "5" => [ 0.55615, 0.04443, 0.03027 ]
  }.freeze

  attr_reader :word, :letters

  def initialize( word, status )
    @word = word
    @letters = word.chars.map { |glyph| Letter.new( glyph, *LETTERS.fetch( glyph, OTHER_LETTER ) ) }
    @digit = DIGITS.fetch( status.to_s[ 0 ], DIGITS[ "4" ] )
  end

  # what the stylesheet sets it with: how wide the word's ink is, the blank before its first letter and the one after its last, how tall its ink is and what of it is under the line; how wide the digit's ink is, and the blank before it
  def measures
    under = letters.map( &:under ).max
    advance, before, after = @digit
    {
      label_ink: letters.sum( &:advance ) - letters.first.before - letters.last.after, label_before: letters.first.before, label_after: letters.last.after,
      label_tall: under + letters.map( &:above ).max, label_under: under,
      digit_ink: advance - before - after, digit_before: before
    }.map { |name, ems| "--#{ name }: #{ ems.round( 5 ) }" }.join( "; " )
  end
end

#	status_label.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
