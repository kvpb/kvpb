require "test_helper"

class ArialBoldTest < ActiveSupport::TestCase
  test "a year is four digits, each 556 thousandths of an em wide" do
    assert_equal 2.224, ArialBold.ems( "2024" )
  end

  test "a line is the sum of its characters, set in capitals" do
    assert_equal 5.334, ArialBold.ems( "sometime" )
    assert_equal ArialBold.ems( "SOMETIME" ), ArialBold.ems( "sometime" )
  end

  test "an accent adds nothing to its letter" do
    assert_equal ArialBold.ems( "ECOLE" ), ArialBold.ems( "École" )
  end

  test "a space counts, and a run of them is one" do
    assert_in_delta 1.722, ArialBold.ems( "A B" ), 0.0005
    assert_equal ArialBold.ems( "A B" ), ArialBold.ems( "A   B" )
  end

  test "the punctuation of a title has widths of its own" do
    assert_equal 0.556, ArialBold.ems( "–" )
    assert_equal 0.278, ArialBold.ems( "’" )
  end

  test "what the table has not is a full em wide" do
    assert_equal 3.0, ArialBold.ems( "カール" )
  end

  test "nothing is no width at all" do
    assert_equal 0.0, ArialBold.ems( "" )
    assert_equal 0.0, ArialBold.ems( nil )
  end
end

#	arial_bold_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
