require "test_helper"

class MarkdownTest < ActiveSupport::TestCase
  def html( text, **options )
    Markdown.new( text, **options ).to_html.strip
  end

  test "titles, with the name GitHub would link them by, and a number after one that is already taken" do
    assert_equal "<h1 id=\"a-title\">A title</h1>\n<h2 id=\"the-second-one\">The second, one!</h2>\n<h2 id=\"a-title-1\">A title</h2>", html( "# A title\n\n## The second, one!\n\nA title\n---" )
  end

  test "rank sets every title lower" do
    assert_equal "<h3 id=\"a\">a</h3>", html( "# a", rank: 2 )
    assert_equal "<h6 id=\"a\">a</h6>", html( "##### a", rank: 4 )
  end

  test "emphasis, but not inside a word, an address or some code" do
    assert_equal "<p><em>a</em> <strong>b</strong> <em><strong>c</strong></em> <del>d</del> snake_case_name 2 * 3 * 4 <code>*e*</code></p>", html( "*a* __b__ ***c*** ~~d~~ snake_case_name 2 * 3 * 4 `*e*`" )
    assert_equal "<p><a href=\"https://a.example/_b_/c\">https://a.example/_b_/c</a></p>", html( "https://a.example/_b_/c" )
  end

  test "a list inside a list, indented by two spaces, stays inside it" do
    assert_equal "<ul><li>a<ul><li>b</li></ul></li><li>c</li></ul>", html( "- a\n  - b\n- c" ).delete( "\n" )
  end

  test "a list that doesn't begin at one, and one whose items are paragraphs" do
    assert_equal "<ol start=\"5\"><li>five</li><li>six</li></ol>", html( "5. five\n6. six" ).delete( "\n" )
    assert_equal "<ul><li><p>a</p></li><li><p>b</p></li></ul>", html( "* a\n\n* b" ).delete( "\n" )
  end

  test "a list of tasks" do
    assert_match %r{<li class="task"><input type="checkbox" disabled(="")? checked(="")?> done</li>}, html( "- [x] done\n- [ ] not done" )
  end

  test "a table, its columns set as its second line says" do
    table = html( "| a | b |\n|:--|--:|\n| 1 | 2 \\| 3 |" )

    assert_match "<th align=\"left\">a</th>", table
    assert_match "<td align=\"right\">2 | 3</td>", table
  end

  test "a block of code is left as it was typed, and drawn by whoever is asked to" do
    assert_equal "<pre lang=\"ruby\"><code>a &lt; b # *c*</code></pre>", html( "```ruby\na < b # *c*\n```" )
    assert_equal "<pre lang=\"ruby\"><code><b>ruby</b></code></pre>", html( "```ruby\na\n```", code: ->( _text, language ) { "<b>#{ language }</b>" } )
  end

  test "a quotation, and one of GitHub's alerts" do
    assert_equal "<blockquote>\n<p>said</p>\n</blockquote>", html( "> said" )
    assert_match "<p class=\"alert_title\">Note</p>", html( "> [!NOTE]\n> mind this" )
  end

  test "pictures and links, named in place or apart, get the address they are given" do
    address = ->( written, kind ) { "/#{ kind }/#{ written }" }

    assert_equal "<p><img src=\"/picture/a.jpg\" alt=\"a\" title=\"b\"></p>", html( "![a](a.jpg \"b\")", address: address )
    assert_equal "<p><a href=\"/link/c.md\">c</a></p>", html( "[c][here]\n\n[here]: c.md", address: address )
  end

  test "a footnote is numbered as it is called, and leads back" do
    page = html( "Said[^why].\n\n[^why]: Because." )

    assert_match "<sup><a id=\"footnote-called-1\" href=\"#footnote-1\">1</a></sup>", page
    assert_match "<li id=\"footnote-1\"><p>Because. <a href=\"#footnote-called-1\">↩</a></p></li>", page
  end

  test "only what a page of text needs gets through" do
    page = html( "<script>alert( 1 )</script>\n\n<b onclick=\"alert( 2 )\">bold</b> [x](javascript:alert(3))\n\n<iframe src=\"https://a.example\"></iframe>" )

    assert_no_match( /<script|onclick|javascript:|<iframe/, page )
    assert_match "<b>bold</b>", page
  end

  test "quotation marks and dashes are printed as the language of the text prints them, and left alone without one" do
    assert_equal "<p>“a” — l’eau</p>", html( "\"a\" --- l'eau", language: "en" )
    assert_equal "<p>«&nbsp;a&nbsp;»</p>", html( "\"a\"", language: "fr" )
    assert_equal "<p>„a“</p>", html( "\"a\"", language: "de" )
    assert_equal "<p>\"a\" --- b</p>", html( "\"a\" --- b" )
  end

  test "the titles are kept, for a table of contents" do
    text = Markdown.new( "# a\n\n## b" )
    text.to_html

    assert_equal [ [ 1, "a" ], [ 2, "b" ] ], text.headings.map { |heading| heading.values_at( :level, :name ) }
  end
end

#	markdown_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
