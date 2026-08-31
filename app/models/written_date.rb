# A date the way a hand writes it, in a file or in the file's name: ISO 8601, Unix time, digits with the day first, or words in English, French, German or Japanese
module WrittenDate
  ISO = /(?<year>\d{4})(?<sign>[-.]?)(?<month>0[1-9]|1[0-2])(?:\k<sign>(?<day>0[1-9]|[12]\d|3[01]))?(?:(?:T(?<hour>[01]\d|2[0-3])[:.\-h\/]?|[ _](?<hour>[01]\d|2[0-3])[:.\-h\/])(?<minute>[0-5]\d)(?:[:.\-m\/]?(?<second>[0-5]\d)(?:[.,](?<fraction>\d{1,9}))?)?s?[ _]?(?<zone>Z|[+-]\d{2}:?\d{2})?)?(?!\d)/i
  # in seconds, milliseconds, microseconds or nanoseconds
  UNIX = /(?<unix>\d{10}(?:\d{3}){0,3})(?!\d)/
  DIGITS = /(?<first>\d{1,2})(?<sign>[.\/])(?<second>\d{1,2})[.\/](?<year>\d{4})/
  JAPANESE = /(?<year>\d{4})年(?<month>\d{1,2})月(?:(?<day>\d{1,2})日)?/
  WORDS = /(?:(?<day>\d{1,2})(?:er|st|nd|rd|th|\.)?[ \u00A0]+)?(?<month>\p{L}{3,})\.?[ \u00A0]+(?:(?<day>\d{1,2})(?:st|nd|rd|th)?,?[ \u00A0]+)?(?<year>\d{4})(?!\d)/i
  HOUR = /(?<hour>\d{1,2})[ \u00A0]?(?:(?:[:h.時]|Uhr)[ \u00A0]?(?:(?<minute>\d{2})分?)?(?::(?<second>\d{2}))?[ \u00A0]?(?<half>[ap]\.?m\.?)?|(?<half>[ap]\.?m\.?))/i
  # what may stand before the day and tells nothing the rest doesn't, the day of the week or an article, and what may stand after the date when nothing but a date is written
  BEFORE = /\A(?:(?:(?:mon|tues|wednes|thurs|fri|satur|sun)day|lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche|montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag|le|am|on|the),?[ \u00A0]+){1,2}/i
  AFTER = /\A[\s,]*(?:(?:at|à|um)\s+)?(?:#{ HOUR }(?:\s*Uhr)?)?[\s.]*\z/i

  # what stands before the first of two dates, and between the two: a slash does between those of ISO 8601 only, and a hyphen with no space around it between those in digits only
  FROM = /\A(?:from|du|de|vom|von)\s+/i
  TO = %r{\s+(?:[-–—~～]|to|until|au|à|bis(?:\s+zum)?)\s+|\s*(?:--|[–—～])\s*|(?<=\d{4}|-\d{2})/(?=\d{4})|(?<=\d)-(?=(?:\d{1,2}[./]){0,2}\d{4}\z)}i

  MONTHS = [ Date::MONTHNAMES.drop( 1 ), ManualTranslation::MONTHS[ :fr ], ManualTranslation::MONTHS[ :de ] ].freeze

  module_function

  # the moment a line of text tells, and nothing if it tells none, or if it tells anything else when it has to be a date alone
  # order: :day or :month, whichever comes first in digits, when something else tells
  def read( text, alone: false, order: nil )
    text = text.to_s.strip
    return moment_from_iso( $~ ) if text =~ /\A#{ ISO }\z/i
    return moment_from_unix( $~[ :unix ] ) if text =~ /\A#{ UNIX }\z/
    match = text.match( /\A#{ DIGITS }(?!\d)/ ) || text.match( /\A#{ JAPANESE }/ ) || text.sub( BEFORE, "" ).match( /\A#{ WORDS }/i )
    return if match.nil? || ( alone && !match.post_match.match?( AFTER ) )
    return moment_from_digits( match, order ) if match.names.include?( "first" )
    month = match[ :month ].match?( /\A\d/ ) ? match[ :month ] : month_named( match[ :month ] )
    moment( match[ :year ], month, match[ :day ], match.post_match ) if month
  end

  # the days a line of text tells, the first and the last: those of a year or of a month when it tells no more, and all those between two dates
  def read_days( text )
    text = text.to_s.strip.sub( FROM, "" )
    first, last = text.split( TO, 2 )
    return days( text ) if last.blank?
    first, last = completed( first, last )
    # when only one of the two tells which of its numbers is the month, it tells it for both
    order = [ first, last ].filter_map { |date| order_told( date.match( /\A#{ DIGITS }\z/ ) ) }.first
    first, last = days( first, order: order ), days( last, order: order )
    first.first..last.last if first && last && first.first <= last.last
  end

  # "14–20 July 2019", "July 14–20, 2019", "07.14-07.20.2019": what one of two dates doesn't say, the other does
  def completed( first, last )
    last = "#{ first.split.first } #{ last }" if first.match?( /\A\p{L}/ ) && last.match?( /\A\d{1,2},? \d{4}\z/ )
    first += last[ %r{[./]\d{4}\z} ].to_s if first.match?( %r{\A\d{1,2}[./]\d{1,2}\z} )
    first = [ first, *last.split.drop( first.split.length ) ].join( " " ) unless days( first )
    [ first, last ]
  end

  def days( text, order: nil )
    return Date.new( $1.to_i ).all_year if text =~ /\A(\d{4})年?\z/
    return ( Date.new( $2.to_i, $1.to_i ).all_month if $1.to_i.between?( 1, 12 ) ) if text =~ %r{\A(\d{1,2})[./](\d{4})\z}
    moment = read( text, alone: true, order: order )
    return unless moment
    month_alone?( text ) ? moment.to_date.all_month : moment.to_date..moment.to_date
  end

  def month_alone?( text )
    return $~[ :day ].nil? if text =~ /\A#{ ISO }\z/i || text =~ /\A#{ JAPANESE }/
    !text.match?( /\A(?:#{ UNIX }|#{ DIGITS })/ ) && text.sub( BEFORE, "" ).match( /\A#{ WORDS }/i )&.[]( :day ).nil?
  end

  # the date a file's name begins or ends with, and the name without it
  def take_off( name )
    if ( match = name.match( /\A(?:#{ ISO }|#{ UNIX })(?=[ _.\-–—]|\z)/i ) || name.match( /(?<=[ _.\-–—(\[])(?:#{ ISO }|#{ UNIX })[)\]]?\z/i ) )
      found = match[ :unix ] ? moment_from_unix( match[ :unix ] ) : moment_from_iso( match )
      return [ found, ( match.pre_match.sub( /[ _.\-–—(\[]+\z/, "" ) + match.post_match.sub( /\A[ _.\-–—]+/, "" ) ) ] if found
    end
    [ nil, name ]
  end

  def moment_from_iso( match )
    second = "#{ match[ :second ] || 0 }.#{ match[ :fraction ] || 0 }".to_r
    numbers = [ match[ :year ], match[ :month ], match[ :day ] || 1, match[ :hour ] || 0, match[ :minute ] || 0 ].map( &:to_i )
    return unless Date.valid_date?( *numbers.first( 3 ) )
    return Time.zone.local( *numbers, second ) unless match[ :zone ]
    # Z tells the moment, not the place; an offset tells both, and the day it is there
    return Time.utc( *numbers, second ).in_time_zone if match[ :zone ].upcase == "Z"
    Time.new( *numbers, second, match[ :zone ].sub( /\A([+-]\d{2}):?(\d{2})\z/, "\\1:\\2" ) )
  end

  def moment_from_unix( digits )
    Time.zone.at( Rational( digits.to_i, 10**( digits.length - 10 ) ) )
  end

  # the month comes first between dots, as Karl writes it (2026-12-25: "07.14.2019-07.20.2019"), the day between slashes, as France does, and either way the other one when it can't
  def moment_from_digits( match, order )
    month, day = match[ :first ].to_i, match[ :second ].to_i
    month, day = day, month if ( order_told( match ) || order || ( match[ :sign ] == "." ? :month : :day ) ) == :day
    moment( match[ :year ], month, day, match.post_match )
  end

  # which of the two numbers is the month, when one is too high to be it
  def order_told( match )
    return if match.nil?
    return :day if 12 < match[ :first ].to_i
    :month if 12 < match[ :second ].to_i
  end

  def moment( year, month, day, rest )
    hour = rest.to_s.match( HOUR )
    number = hour ? hour[ :hour ].to_i : 0
    if hour && hour[ :half ]
      number %= 12
      number += 12 if hour[ :half ].downcase.start_with?( "p" )
    end
    return unless Date.valid_date?( year.to_i, month.to_i, ( day || 1 ).to_i ) && number < 24
    Time.zone.local( year.to_i, month.to_i, ( day || 1 ).to_i, number, hour ? hour[ :minute ].to_i : 0, hour ? hour[ :second ].to_i : 0 )
  end

  def month_named( name )
    name = plain( name )
    MONTHS.filter_map { |months| months.index { |month| plain( month ).start_with?( name ) } }.first&.+( 1 )
  end

  def plain( word )
    I18n.transliterate( word.to_s ).downcase
  end
end

#	written_date.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
