require "test_helper"

# The word above the number of a status code's page, and the measures it is set with (Karl, 2026-12-25: "Just print 'code' instead of 'error'.", "that word, in this case 'code', spans the width of the first character of the code")
class StatusLabelTest < ActiveSupport::TestCase
  WORDS = [ "code", *ManualTranslation::WORDS.fetch( "code" ).values ].freeze

  def measure( label, name )
    label.measures[ /--#{ name }: (-?[\d.]+)/, 1 ].to_f
  end

  test "every letter of the word, in every language, has its measures" do
    assert_equal %w[ code Code コード ], WORDS
    WORDS.each { |word| assert_empty word.chars - StatusLabel::LETTERS.keys, word }
  end

  # test "the word has no more letters than 'I am' has characters, since each becomes one of those on a fake page" do
  #   WORDS.each { |word| assert_operator word.length, :<=, ErrorRewrite::LABEL, word }
  # end

  test "the word has no more letters than the first line of the easter egg has characters, in the same language, since each becomes one of those" do
    { nil => "code", **ManualTranslation::WORDS.fetch( "code" ) }.each do |language, word|
      sentence = ManualTranslation::WORDS.dig( ErrorRewrite::TEXT, language ) || ErrorRewrite::TEXT
      assert_operator word.length, :<=, ErrorRewrite.new( sentence ).label.size, word
    end
  end

  test "its ink runs from its first letter to its last, less the blanks at the two ends" do
    label = StatusLabel.new( "code", 404 )

    assert_equal 0.0415, measure( label, "label_before" )
    assert_equal 0.0371, measure( label, "label_after" )
    assert_in_delta 0.5562 + 0.6108 + 0.6108 + 0.5562 - 0.0415 - 0.0371, measure( label, "label_ink" ), 0.00001
    # from the foot of its round letters to the top of its d
    assert_in_delta 0.0117 + 0.7158, measure( label, "label_tall" ), 0.00001
  end

  test "the digit it spans is the number's first" do
    assert_in_delta 0.51465, measure( StatusLabel.new( "code", 404 ), "digit_ink" ), 0.00001
    assert_in_delta 0.48145, measure( StatusLabel.new( "code", 503 ), "digit_ink" ), 0.00001
    # a 1 is the narrowest of the five that a code begins with
    assert_in_delta 0.31445, measure( StatusLabel.new( "code", 100 ), "digit_ink" ), 0.00001
    assert_equal %w[ 1 2 3 4 5 ], StatusLabel::DIGITS.keys
  end

  test "a letter whose measures are not known is set all the same" do
    assert_operator measure( StatusLabel.new( "état", 404 ), "label_ink" ), :>, 1
  end
end

#	status_label_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
