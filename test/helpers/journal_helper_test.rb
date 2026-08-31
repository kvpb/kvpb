require "test_helper"

class JournalHelperTest < ActionView::TestCase
  include ApplicationHelper

  def admin? = false

  def stories( *texts )
    texts.map.with_index { |text, i| Edition.receive( "story #{ i }.md", text ) }.map { |edition| [ edition.article, edition ] }
  end

  def text_of( words )
    ( [ "word" ] * words ).join( " " )
  end

  test "every row of the paper is full, whatever the number of its columns and of its stories" do
    lengths = [ 900, 60, 300, 1200, 40, 500, 20, 800, 150, 400 ]
    all = stories( *lengths.map.with_index { |length, i| "# Title #{ i }\n\n#{ text_of( length ) }" } )

    ( 1..10 ).each do |number|
      ( 2..12 ).each do |columns|
        widths = story_widths( all.first( number ), columns )
        filled = widths.reduce( 0 ) { |sum, width| sum == columns ? width : sum + width }

        assert_equal number, widths.length
        assert_equal columns, filled, "#{ number } stories in #{ columns } columns: #{ widths.inspect }"
      end
    end
  end

  test "no story is wider than the lead of the day on its row" do
    all = stories( text_of( 40 ), text_of( 2000 ), text_of( 2000 ) )
    widths = story_widths( all, 6 )
    row = widths.each_with_object( [] ) { |width, first| first << width if first.sum < 6 }

    assert_equal row.max, row.first
  end

  test "a story is as high as its text is long, by its columns, and its beginning is never more than so many lines" do
    ( _, story ), = stories( "# Title\n\n#{ text_of( 580 ) }" )
    least, most = story_heights( story, 1 )

    assert_in_delta 100, most - least + JournalHelper::JOURNAL_LINES_LEAST, 1
    assert_in_delta 50, story_heights( story, 2 ).then { |heights| heights.last - heights.first } + JournalHelper::JOURNAL_LINES_LEAST, 1
  end

  test "a title that isn't there is told, in grey" do
    Current.language = "fr"

    assert_dom_equal "<span class=\"untitled\" lang=\"fr\">sans titre</span>", article_title( nil )
    assert_equal "Zion", article_title( "Zion" )
  end

  test "a story's beginning has neither links nor calls of notes, which are its own page's" do
    ( _, story ), = stories( "Said[^why] [there](https://a.example).\n\n[^why]: Because." )

    assert_equal "<p>Said there.</p>", story_beginning( story, 10 )
  end

  test "a whole story doesn't print again the picture at its head" do
    ( _, story ), = stories( "One.\n\n![A canyon](canyon.jpg)\n\nTwo." )

    assert_equal "<p>One.</p><p>Two.</p>", story_whole( story ).delete( "\n" )
    assert story.thumbnail
  end

  test "every choice of the settings has its words" do
    assert_equal Setting::CHOICES.keys, SettingsHelper::CHOICE_LABELS.keys
    Setting::CHOICES.each { |name, values| assert_equal values, SettingsHelper::CHOICE_LABELS.fetch( name ).last.keys, name }
  end
end

#	journal_helper_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
