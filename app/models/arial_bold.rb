# The width of a line of lettering set in Arial Bold, in ems: the advance of each of its characters, added up. What lets the map of the
# years size the lettering of a square by the square before the page is drawn, instead of measuring it in the browser afterwards — a
# line of N ems at a font size of 1/N of its square is exactly as wide as the square. The advances are the face's own, in thousandths of an
# em, from space to tilde: the standard metrics of Arial Bold and of Helvetica Bold, which Arial was drawn to match. The map sets
# capitals, so the text is capitalised first; an accent adds nothing to the width of its letter; and anything the table has not — the
# Japanese lines, a character from another alphabet — is a full em wide, as it is in the face that stands behind Arial on the page.
# Kerning is left out, and the lettering this is for is set without it (font-kerning: none), which is what makes the width exact: checked
# against the browser, a line comes out to within a thousandth of an em
class ArialBold
  ADVANCES = [
    278, 333, 474, 556, 556, 889, 722, 238, 333, 333, 389, 584, 278, 333, 278, 278, 556, 556, 556,
    556, 556, 556, 556, 556, 556, 556, 333, 333, 584, 584, 584, 611, 975, 722, 722, 722, 722, 667,
    611, 778, 722, 278, 556, 722, 611, 833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, 667,
    667, 611, 333, 278, 333, 584, 556, 333, 556, 611, 556, 611, 556, 333, 611, 611, 278, 278, 556,
    278, 889, 611, 611, 611, 611, 389, 556, 333, 611, 556, 778, 556, 556, 500, 389, 280, 389, 584
  ].freeze

  # The typographic punctuation the titles are set with, which smart_quotes makes of straight quotes and hyphens
  PUNCTUATION = { "–" => 556, "—" => 1000, "‘" => 278, "’" => 278, "“" => 500, "”" => 500, "…" => 1000, "•" => 350, "·" => 333 }.freeze

  FULL_EM = 1000

  # How many ems wide a line is, to three places: 0 for nothing
  def self.ems( text )
    thousandths = text.to_s.squish.upcase.unicode_normalize( :nfd ).each_char.sum { |character| advance( character ) }
    ( thousandths / 1000.0 ).round( 3 )
  end

  def self.advance( character )
    return 0 if character.match?( /\p{M}/ )
    return ADVANCES[ character.ord - 32 ] if character.between?( " ", "~" )
    PUNCTUATION.fetch( character, FULL_EM )
  end
  private_class_method :advance
end

#	arial_bold.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
