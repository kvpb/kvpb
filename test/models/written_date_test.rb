require "test_helper"

class WrittenDateTest < ActiveSupport::TestCase
  def read( text )
    Time.use_zone( "Paris" ) { WrittenDate.read( text )&.iso8601( 3 ) }
  end

  test "digits, the ISO's way, with an hour or without, and a zone or the place's own" do
    assert_equal "2026-12-25T00:00:00.000+01:00", read( "2026-12-25" )
    assert_equal "2026-12-25T10:30:00.000+01:00", read( "20261225T1030" )
    assert_equal "2026-12-25T11:30:15.123+01:00", read( "2026-12-25T10:30:15.123456789Z" )
    assert_equal "2026-12-25T10:30:00.000+01:00", read( "2026-12-25 10h30" )
    # an offset tells the place too, and the day it is there
    assert_equal "2026-12-25T01:00:00.000+09:00", read( "2026-12-25T01:00+0900" )
  end

  test "a fraction of a second is kept to the nanosecond" do
    assert_equal 123_456_789, WrittenDate.read( "2026-12-25T10:30:15.123456789Z" ).nsec
    assert_equal 123_456_789, WrittenDate.read( "1766659800123456789" ).nsec
  end

  test "in digits the month comes first between dots, as Karl writes it, and the day between slashes, unless it can't" do
    assert_equal "2026-01-02T00:00:00.000+01:00", read( "01.02.2026" )
    assert_equal "2026-02-01T00:00:00.000+01:00", read( "01/02/2026" )
    assert_equal "2026-02-13T00:00:00.000+01:00", read( "13.02.2026" )
    assert_equal "2026-12-25T20:05:00.000+01:00", read( "12/25/2026 8:05 pm" )
  end

  test "words, in the site's four languages" do
    [ "25 December 2026", "December 25, 2026", "Friday, 25 December 2026", "Dec 25 2026", "25 décembre 2026", "vendredi 25 décembre 2026", "25. Dezember 2026", "Freitag, 25. Dezember 2026", "2026年12月25日" ].each do |text|
      assert_equal "2026-12-25T00:00:00.000+01:00", read( text ), text
    end
    assert_equal "2026-08-01T00:00:00.000+02:00", read( "le 1er août 2026" )
    assert_equal "2026-12-25T14:30:00.000+01:00", read( "25. Dezember 2026, 14.30 Uhr" )
  end

  test "what isn't a date isn't taken for one" do
    [ "", nil, "Zion", "2026-02-30", "In December 2026 we left", "3 men in a boat 1889", "31.02.2026" ].each { |text| assert_nil read( text ), text.inspect }
  end

  test "a line that must be a date alone isn't one as soon as it says anything else" do
    assert_not_nil WrittenDate.read( "25 December 2026, in the evening" )
    [ "December 2026, a diary", "25 December 2026, in the evening", "1. Mai 1890 in Berlin" ].each { |text| assert_nil WrittenDate.read( text, alone: true ), text }
    [ "Friday 25 December 2026 at 10:30", "le vendredi 25 décembre 2026 à 10 h 30", "25. Dezember 2026, 14.30 Uhr", "December 25, 2026 8 pm", "25/12/2026", "2026年12月25日 10時30分" ].each { |text| assert_not_nil WrittenDate.read( text, alone: true ), text }
  end

  test "the hour, on twenty-four hours or twelve" do
    assert_equal "2026-12-25T20:00:00.000+01:00", read( "December 25, 2026 8 pm" )
    assert_equal "2026-12-25T00:15:00.000+01:00", read( "December 25, 2026 12:15 am" )
    assert_equal "2026-12-25T10:30:00.000+01:00", read( "2026年12月25日 10時30分" )
    assert_equal "2026-12-25T10:30:00.000+01:00", read( "le vendredi 25 décembre 2026 à 10 h 30" )
  end

  test "a date is taken off one end of a name or the other, and the rest is left" do
    assert_equal [ "2026-12-25", "a day in Zion" ], WrittenDate.take_off( "2026-12-25 a day in Zion" ).then { |date, rest| [ date.to_date.iso8601, rest ] }
    assert_equal [ "2026-12-25", "a day in Zion" ], WrittenDate.take_off( "a day in Zion (2026-12-25)" ).then { |date, rest| [ date.to_date.iso8601, rest ] }
    assert_equal [ nil, "2001 A Space Odyssey" ], WrittenDate.take_off( "2001 A Space Odyssey" )
  end

  test "the days a line tells: one, a month's, a year's, or all those between two dates" do
    { "2019" => "2019-01-01 2019-12-31", "July 2019" => "2019-07-01 2019-07-31", "2019年7月14日" => "2019-07-14 2019-07-14", "14/07/2019 - 20/07/2019" => "2019-07-14 2019-07-20", "2019-07-14/2019-07-20" => "2019-07-14 2019-07-20",
      "14–20 July 2019" => "2019-07-14 2019-07-20", "July 14–20, 2019" => "2019-07-14 2019-07-20", "du 14 au 20 juillet 2019" => "2019-07-14 2019-07-20", "de juillet à août 2019" => "2019-07-01 2019-08-31", "vom 14. bis zum 20. Juli 2019" => "2019-07-14 2019-07-20",
      "2019年7月14日～2019年7月20日" => "2019-07-14 2019-07-20", "from 2019 to 2021" => "2019-01-01 2021-12-31",
      "07.14.2019-07.20.2019" => "2019-07-14 2019-07-20", "07.08.2019-07.20.2019" => "2019-07-08 2019-07-20", "07.08.2019-20.08.2019" => "2019-08-07 2019-08-20", "07.08.2019-08.09.2019" => "2019-07-08 2019-08-09", "07.14-07.20.2019" => "2019-07-14 2019-07-20",
      "07.2019-08.2019" => "2019-07-01 2019-08-31", "07.2019" => "2019-07-01 2019-07-31", "2019-2021" => "2019-01-01 2021-12-31", "14/07/2019-20/07/2019" => "2019-07-14 2019-07-20" }.each do |text, days|
      found = WrittenDate.read_days( text )
      assert_equal days, "#{ found.first } #{ found.last }", text
    end
    [ "", nil, "Zion", "2019-13", "13.2019", "13.13.2019", "31/02/2019", "14 au 20", "2019-07-20/2019-07-14" ].each { |text| assert_nil WrittenDate.read_days( text ), text.inspect }
  end
end

#	written_date_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
