require "test_helper"

class ManuscriptTest < ActiveSupport::TestCase
  include WordTestHelper

  WRITTEN_AT = Time.utc( 2026, 1, 2 )
  RECEIVED_AT = Time.utc( 2026, 1, 3, 4, 5, 6.123456789r )

  def manuscript( name, text = "Text.", **options )
    Manuscript.new( name, text, written_at: WRITTEN_AT, received_at: RECEIVED_AT, **options )
  end

  test "the title, the date, the language and the kind are looked for in the file's name, when the file doesn't tell them" do
    read = manuscript( "2026-12-25 a day in Zion.en.opinion.md" )

    assert_equal [ "a day in Zion", "en", "opinion", "a-day-in-zion" ], [ read.headline, read.language, read.kind, read.identifier ]
    assert_equal "2026-12-25", read.dated_at.to_date.iso8601
    assert_equal( { headline: "name", language: "name", kind: "name", date: "name" }, read.found.slice( :headline, :language, :kind, :date ) )
  end

  test "what the file tells wins over its name" do
    read = manuscript( "2026-12-25 zion.en.md", "---\ntitle: Zion, again\nsous-titre: L'eau\ndate: 24 December 2026\nlangue: français\nkind: log\nauthor: Someone\n---\n\nText.\n" )

    assert_equal [ "Zion, again", "L’eau", "fr", "log", "Someone" ], [ read.headline, read.subheadline, read.language, read.kind, read.author ]
    assert_equal "2026-12-24", read.dated_at.to_date.iso8601
    assert_equal "file", read.found[ :date ]
    assert_equal "<p>Text.</p>", read.body
  end

  test "the first title of the text is the article's, the one right under it its subtitle, and both leave the text" do
    read = manuscript( "x.md", "# The title\n\n## The subtitle\n\nText.\n\n# A section\n" )

    assert_equal [ "The title", "The subtitle" ], [ read.headline, read.subheadline ]
    assert_equal "<p>Text.</p>\n<h2 id=\"a-section\">A section</h2>", read.body
  end

  test "an article always has a date: the file's own, and failing that the moment it came in, to the nanosecond" do
    assert_equal WRITTEN_AT, manuscript( "zion.md" ).dated_at
    without = Manuscript.new( "zion.md", "Text.", received_at: RECEIVED_AT )

    assert_equal RECEIVED_AT, without.dated_at
    assert_equal 123_456_789, without.dated_at.nsec
    assert_equal "reception", without.found[ :date ]
  end

  test "an article may have no title" do
    read = manuscript( "2026-12-25.md" )

    assert_nil read.headline
    assert_equal "nowhere", read.found[ :headline ]
  end

  test "a text file is read as Markdown, or printed as it was typed" do
    assert_equal "<p><strong>a</strong></p>", manuscript( "x.txt", "**a**" ).body
    assert_equal "<div class=\"raw\">**a** &lt;b&gt;</div>", manuscript( "x.txt", "**a** <b>", raw: true ).body
  end

  test "a text that isn't in UTF-8 is read as Windows writes it" do
    assert_equal "<p>l’été</p>", manuscript( "x.md", "l'\xE9t\xE9".b ).body
  end

  test "French holds its signs to the word before them" do
    body = manuscript( "x.fr.md", "Quoi ? \"Oui\" ! Ceci : cela" ).body

    assert_equal "<p>Quoi\u202F? «&nbsp;Oui&nbsp;»\u202F! Ceci&nbsp;: cela</p>", body
  end

  test "a picture alone in its paragraph is a figure, its title is its caption, and its address is the one it is given" do
    body = manuscript( "x.md", "![A canyon](canyon.jpg \"At noon\")\n\n![](https://a.example/b.png)", address: ->( name ) { "/pictures/#{ name }" } ).body

    assert_match "<figure><img src=\"/pictures/canyon.jpg\" alt=\"A canyon\"><figcaption>At noon</figcaption></figure>", body
    assert_match "https://a.example/b.png", body
  end

  test "the first page of a Word file is told, line by line, and isn't printed" do
    file = word_file( [ word_paragraph( "A day in Zion" ), word_paragraph( "Sandstone, water and patience" ), word_paragraph( "date: 25 December 2026" ), word_paragraph( "opinion" ), WordTestHelper::PAGE_BREAK, word_paragraph( "The text." ) ].join )
    read = manuscript( "x.docx", file )

    assert_equal [ "A day in Zion", "Sandstone, water and patience", "opinion" ], [ read.headline, read.subheadline, read.kind ]
    assert_equal "2026-12-25", read.dated_at.to_date.iso8601
    assert_equal "<p>The text.</p>", read.body
  end
end

#	manuscript_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
