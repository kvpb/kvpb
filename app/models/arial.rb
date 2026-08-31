# How wide plain text is, set in Arial, in ems, as it is written: ArialBold is the same for lettering, which is bold and in capitals. What lets the title of a place
# that is open on the map be twice as large as the text under it, but where one of its words would then be wider than the column, as on a phone, without anything being
# measured in the browser. The advances are the face's own, in thousandths of an em, from space to tilde. An accent adds nothing to the width of its letter, and what
# the tables have not is a full em wide
class Arial
  ADVANCES = [
    278, 278, 355, 556, 556, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278, 278, 556, 556, 556,
    556, 556, 556, 556, 556, 556, 556, 278, 278, 584, 584, 584, 556, 1015, 667, 667, 722, 722, 667,
    611, 778, 722, 278, 500, 667, 556, 833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, 667,
    667, 611, 278, 278, 278, 469, 556, 333, 556, 556, 500, 556, 556, 278, 556, 556, 222, 222, 500,
    222, 833, 556, 556, 556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500, 334, 260, 334, 584
  ].freeze

  # The punctuation that smart_quotes makes, and the letters that are not one with an accent
  OTHERS = {
    "–" => 556, "—" => 1000, "‘" => 222, "’" => 222, "“" => 333, "”" => 333, "«" => 556, "»" => 556, "…" => 1000, "·" => 333,
    "œ" => 944, "Œ" => 1000, "æ" => 889, "Æ" => 1000, "ø" => 611, "Ø" => 778, "ß" => 611, "ł" => 222, "Ł" => 556, "đ" => 556, "ı" => 278, "ð" => 556, "þ" => 556
  }.freeze

  FULL_EM = 1000

  # How many ems wide a line is, to three places: 0 for nothing
  def self.ems( text )
    ( text.to_s.squish.unicode_normalize( :nfd ).each_char.sum { |character| advance( character ) } / 1000.0 ).round( 3 )
  end

  # And the widest word of a text, whose lines are broken at its spaces and after its hyphens: a column as wide as that cuts none in two. Rounded up, never to be told narrower than it is
  def self.widest_word( text )
    text.to_s.split( /\s+|(?<=[-–—])/ ).map { |word| ems( word ) }.max.to_f.ceil( 2 )
  end

  def self.advance( character )
    return 0 if character.match?( /\p{M}/ )
    return ADVANCES[ character.ord - 32 ] if character.between?( " ", "~" )
    OTHERS.fetch( character, FULL_EM )
  end
  private_class_method :advance
end

#	arial.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
