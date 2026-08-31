require "test_helper"

class EditionTest < ActiveSupport::TestCase
  def receive( name, text = "Text.", publish: true )
    Edition.receive( name, text ).tap { |edition| edition.publish if publish }
  end

  test "a file that comes in is out of the journal until it is published" do
    edition = receive( "2026-12-01 zion.md", "# Zion\n\nText.", publish: false )

    assert_equal "zion", edition.article.identifier
    assert_not edition.published?
    assert_not edition.article.published?

    edition.publish

    assert edition.article.published?
    assert_equal "2026-12-01", edition.article.published_at.to_date.iso8601
    assert_equal "Zion", edition.article.headline
  end

  test "files of one name in several languages are one article, served in the visitor's, then in English, French or German" do
    english, french, german = [ "zion.en.md", "zion.fr.md", "zion.de.md" ].map { |name| receive( name, name ) }
    article = english.article.reload

    assert_equal [ article ] * 3, [ english, french, german ].map( &:article )
    assert_equal french, article.edition_for( "fr" )
    assert_equal german, article.edition_for( "de" )
    assert_equal english, article.edition_for( "ja" )

    english.discard

    assert_equal french, article.reload.edition_for( "ja" )
  end

  test "a file named apart may tell which article it is of" do
    english = receive( "zion.en.md" )
    french = receive( "le canyon.fr.md", "article: zion\n\nTexte." )

    assert_equal english.article, french.article
  end

  test "a later file, on the same article in the same language, is an update of it: the article keeps its date, and tells it" do
    first = receive( "2026-12-01 zion.md", "First." )
    later = receive( "zion.md", "Later." )
    article = first.article.reload

    assert_equal first.article, later.article
    assert_equal later, article.edition_for( "en" )
    assert_equal "2026-12-01", article.published_at.to_date.iso8601
    assert_equal later.local( later.published_at ).to_date, article.updated_for( later )
  end

  test "or takes the place of the former one, which then counts for nothing" do
    first = receive( "2026-12-01 zion.md", "First." )
    later = receive( "zion.md", "Later.", publish: false )
    later.take_place_of( first )
    later.publish
    article = first.article.reload

    assert_equal later, article.edition_for( "en" )
    assert_nil article.updated_for( later )
    assert_includes JournalFolder.names, "2026-12-01 zion.md"
  end

  test "an article is of the day it is dated where it was written, wherever the server is" do
    paris = Time.use_zone( "Europe/Paris" ) { receive( "2026-01-01 zion.md" ) }
    offset = Time.use_zone( "Europe/Paris" ) { receive( "bryce.md", "date: 2026-01-01T01:00:00+09:00\n\nText." ) }

    assert_equal [ Time.utc( 2025, 12, 31, 23 ), Date.new( 2026, 1, 1 ), "Europe/Paris" ], [ paris.dated_at, paris.dated_on, paris.zone ]
    assert_equal [ Time.utc( 2025, 12, 31, 16 ), Date.new( 2026, 1, 1 ) ], [ offset.dated_at, offset.dated_on ]
    assert_equal Date.new( 2026, 1, 1 ), paris.article.published_on
    # and so it stays when the file is read again
    paris.reload.read_file
    assert_equal Date.new( 2026, 1, 1 ), paris.reload.dated_on
  end

  test "a date still to come schedules" do
    edition = receive( "2999-01-01 later.md" )

    assert edition.scheduled?
    assert_not edition.article.reload.published?

    travel_to Time.zone.local( 2999, 1, 2 ) do
      assert edition.published?
      assert edition.article.published?
    end
  end

  test "a file can be given to another article, and one no file is left of disappears" do
    zion, bryce = receive( "zion.md" ), receive( "bryce.fr.md" )
    alone = bryce.article
    bryce.move_to( zion.article )

    assert_equal zion.article, bryce.reload.article
    assert_not Article.exists?( alone.id )
  end

  test "a deleted file leaves the folder, and its article goes with the last of them" do
    edition = receive( "zion.md" )
    edition.discard

    assert_empty JournalFolder.names
    assert_not Article.exists?( edition.article_id )
  end

  test "an article that was commented on stays, out of the journal, when its last file goes" do
    edition = receive( "zion.md" )
    edition.article.comments.create!( author_name: "A visitor", author_email: "visitor@example.com", body: "Nice." )
    edition.discard

    assert Article.exists?( edition.article_id )
  end

  test "a picture is only kept, beside the texts that name it" do
    assert_nil Edition.receive( "canyon.jpg", "\xFF\xD8\xFF".b )
    edition = receive( "zion.md", "![A canyon](canyon.jpg)" )

    assert_equal "/journal/pictures/canyon.jpg", edition.thumbnail[ "src" ]
  end

  test "what the journal doesn't read is refused, and nothing of it is kept" do
    [ [ "zion.pages", "a" ], [ "zion", "a" ], [ "zion.docx", "not a Word file" ], [ "picture.svg", "<svg/>" ] ].each do |name, bytes|
      assert_raises( WordDocument::Unreadable, name ) { Edition.receive( name, bytes ) }
    end
    assert_empty JournalFolder.names
    assert_no_difference( "Article.count" ) { assert_raises( WordDocument::Unreadable ) { Edition.receive( "zion.docx", "" ) } }
  end

  test "an article has an address no other page has" do
    assert_equal "pictures-2", receive( "pictures.md" ).article.identifier
    assert_equal "no-title", receive( "2026-12-25.md" ).article.identifier
  end

  test "the beginning is whole paragraphs, up to a number of words" do
    edition = receive( "zion.md", "One two three.\n\n* a list\n\nFour five.\n\nSix." )

    assert_equal [ "One two three." ], edition.beginning( 3 ).map( &:text )
    assert_equal [ "One two three.", "Four five." ], edition.beginning( 4 ).map( &:text )
  end
end

#	edition_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
