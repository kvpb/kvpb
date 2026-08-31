require "test_helper"

class ArialTest < ActiveSupport::TestCase
  test "a line is the sum of its characters, as they are written" do
    assert_equal 2.224, Arial.ems( "2024" )
    assert_equal 2.945, Arial.ems( "Roma," )
    assert_equal 0.0, Arial.ems( "" )
    assert_operator Arial.ems( "ROMA" ), :>, Arial.ems( "roma" )
  end

  test "an accent adds nothing to its letter, and quotes and ligatures have widths of their own" do
    assert_equal Arial.ems( "Cevennes" ), Arial.ems( "Cévennes" )
    assert_equal 0.222, Arial.ems( "’" )
    assert_equal 0.944, Arial.ems( "œ" )
    assert_equal 3.0, Arial.ems( "カール" )
  end

  test "the widest word is told rounded up, a word ending at a space or after its hyphen" do
    assert_equal 6.225, Arial.ems( "internazionale" )
    assert_equal 6.23, Arial.widest_word( "aeroporto internazionale di Roma-Fiumicino" )
    assert_equal Arial.ems( "Fiumicino" ).ceil( 2 ), Arial.widest_word( "Roma-Fiumicino" )
    assert_equal 0.0, Arial.widest_word( "" )
    assert_equal 0.0, Arial.widest_word( nil )
  end
end

#	arial_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
