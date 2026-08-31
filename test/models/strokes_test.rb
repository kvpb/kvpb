require "test_helper"

# The strokes that the letters of the easter egg go and come by, as those of Metal Gear Solid 3's (Karl, 2026-12-25: "The timer of the transformation of the letters is the same as the one of that of 'Ocelot is dead' into 'Time paradox' in MGS3.")
class StrokesTest < ActiveSupport::TestCase
  # whether a point is inside an outline, by how many of its sides are to the right of it
  def inside?( outline, x, y )
    points = outline.split( ", " ).map { |point| point.split.map( &:to_f ) }
    points.each_with_index.count do |( x1, y1 ), place|
      x0, y0 = points[ place - 1 ]
      ( y0 > y ) != ( y1 > y ) && x < ( x1 - x0 ) * ( y - y0 ) / ( y1 - y0 ) + x0
    end.odd?
  end

  test "a letter has the strokes one writes it with, those of the game" do
    { "I" => 3, "a" => 3, "m" => 3, "E" => 3, "r" => 4, "o" => 4 }.each { |letter, strokes| assert_equal strokes, Strokes.write( letter ).size + 1, letter }
    # one for what has no outline: the period, and the kana of a single line
    [ ".", "レ", "ノ", "ー" ].each { |character| assert_empty Strokes.write( character ) }
  end

  test "the old character goes from the first step on, and the new one is whole at the last" do
    assert_equal [ 0, 1, 2 ], Strokes.erase( "0" ).map( &:first )
    assert_equal [ 0 ], Strokes.erase( "7" ).map( &:first )
    assert_equal [ 1, 2, 3 ], Strokes.write( "o" ).map( &:first )
    assert_equal [ 3 ], Strokes.write( "ハ" ).map( &:first )
    # two changing characters never need more than there are steps
    assert Strokes::ERASED.values.concat( Strokes::WRITTEN.values ).all? { |outlines| outlines.size < Strokes::STEPS }
  end

  test "every digit a number has, and every letter of the word above it in any language, is taken apart" do
    words = [ "code", *ManualTranslation::WORDS[ "code" ].values ]

    ( ( "0".."9" ).to_a + words.join.chars.uniq - [ "ー" ] ).each { |character| assert_not_empty Strokes.erase( character ), character }
  end

  test "what a new character has got it keeps, in each pixel of its cell" do
    Strokes::WRITTEN.each do |character, outlines|
      outlines.each_cons( 2 ) do |before, after|
        7.times.to_a.product( 7.times.to_a ) { |x, y| assert inside?( after, x + 0.5, y + 0.5 ), "#{ character } at #{ x }, #{ y }" if inside?( before, x + 0.5, y + 0.5 ) }
      end
    end
  end

  test "an outline is given in ems of the character, from the top left of its box" do
    # a digit's top is 0.18727 em under that of the box that Arial gives it
    assert_equal [ 0, "polygon( 0.0em 0.2473em, 0.28em 0.6473em, 0.0em 1.0473em, 0.7em 1.0473em, 0.7em 0.2473em )" ], Strokes.erase( "c" ).first
    assert_equal [ 3, "polygon( -0.125em -0.125em, 1.125em -0.125em, 1.125em 0.1875em, -0.125em 0.1875em )" ], Strokes.write( "ラ" ).first
  end
end

#	strokes_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
