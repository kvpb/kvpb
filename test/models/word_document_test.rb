require "test_helper"

class WordDocumentTest < ActiveSupport::TestCase
  include WordTestHelper

  def word( *blocks, **options )
    WordDocument.new( word_file( [ word_paragraph( "The first page" ), WordTestHelper::PAGE_BREAK, *blocks ].join, **options ), address: ->( name ) { "/pictures/#{ name }" } )
  end

  test "the first page is told apart from the text" do
    document = word( word_paragraph( "The text." ) )

    assert_equal [ "The first page" ], document.information
    assert_equal "<p>The text.</p>", document.to_html.strip
  end

  test "titles are known by their rank, whatever the language Word was in when it named their style" do
    html = word( word_paragraph( "One", paragraph: '<w:pStyle w:val="Titre1"/>' ), word_paragraph( "Two", paragraph: '<w:pStyle w:val="Titre2"/>' ) ).to_html

    # the page has its own title above them, which was on the first page
    assert_match( %r{<h2 id="one"[^>]*>One</h2>\n<h3 id="two"[^>]*>Two</h3>}, html )
  end

  test "bold, italic and what is set by hand, the rest being the patch's" do
    document = word( word_paragraph( "a", run: "<w:b/>" ), word_paragraph( "b", run: '<w:i/><w:rFonts w:ascii="Georgia"/><w:sz w:val="48"/><w:color w:val="C00000"/>' ) )

    assert_match "<strong>a</strong>", document.to_html
    assert_match( /<em[^>]*>.*b.*<\/em>|<span[^>]*><em>b<\/em><\/span>/, document.to_html )
    assert_match "font-family: 'Georgia'", document.patch
    assert_match "font-size: 24pt !important", document.patch
    assert_match "color: rgb( 192, 0, 0 ) !important", document.patch
  end

  test "a colour chosen on white paper is lightened by night" do
    patch = word( word_paragraph( "a", run: '<w:color w:val="1F3864"/>' ) ).patch

    assert_match( /:root\[data-theme="dark"\] #article_text [^{]+\{\n\tcolor: oklch\( from rgb\( 31, 56, 100 \)/, patch )
  end

  test "the patch of a file touches nothing but the text of its own article" do
    patch = word( word_paragraph( "a", run: '<w:color w:val="1F3864"/>', paragraph: '<w:ind w:left="720" w:right="720"/>' ) ).patch

    patch.scan( /^([^\t}\n][^{]*)\{/ ).flatten.each { |selector| assert_match( /\A(:root\[data-theme="dark"\] )?#article_text /, selector ) }
    assert_match "--left: 36pt !important", patch
    assert_match "--right: 36pt !important", patch
  end

  test "a file with nothing set by hand has no patch" do
    assert_empty word( word_paragraph( "The text." ) ).patch
  end

  test "a list inside a list, and a numbered one" do
    item = ->( text, level, number ) { word_paragraph( text, paragraph: "<w:numPr><w:ilvl w:val=\"#{ level }\"/><w:numId w:val=\"#{ number }\"/></w:numPr>" ) }
    html = word( item.call( "one", 0, 1 ), item.call( "one a", 1, 1 ), item.call( "two", 0, 1 ), word_paragraph( "between" ), item.call( "1st", 0, 2 ) ).to_html.delete( "\n" )

    assert_match( %r{<ul[^>]*><li[^>]*>.*one.*<[uo]l[^>]*><li[^>]*>.*one a.*</li></[uo]l></li><li[^>]*>.*two.*</li></ul>}, html )
    assert_match( %r{<ol[^>]*><li[^>]*>.*1st.*</li></ol>}, html )
  end

  test "a picture is a figure, its caption with it, and its bytes are the file's own" do
    bytes = Base64.decode64( "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==" )
    drawing = '<w:p><w:r><w:drawing><wp:inline><wp:extent cx="3810000" cy="1905000"/><wp:docPr id="1" name="x" descr="The canyon"/><a:graphic><a:graphicData><pic:pic><pic:blipFill><a:blip r:embed="rId_image1.png"/></pic:blipFill></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>'
    document = word( drawing, word_paragraph( "At noon", paragraph: '<w:pStyle w:val="Lgende"/>' ), pictures: { "image1.png" => bytes } )

    assert_match( %r{<figure[^>]*><img src="/pictures/image1.png" alt="The canyon"[^>]*><figcaption[^>]*>.*At noon.*</figcaption></figure>}, document.to_html.delete( "\n" ) )
    assert_equal bytes, document.picture( "image1.png" )
    assert_nil document.picture( "../document.xml" )
  end

  test "links, whichever of the two ways Word writes them, and what was struck out while the changes were tracked" do
    field = '<w:p><w:r><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText xml:space="preserve"> HYPERLINK "https://kvpb.fr" </w:instrText></w:r><w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>field</w:t></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r><w:del><w:r><w:delText>gone</w:delText></w:r></w:del></w:p>'
    html = word( '<w:p><w:hyperlink r:id="rIdL"><w:r><w:t>there</w:t></w:r></w:hyperlink></w:p>', field, links: { "rIdL" => "https://a.example/?a=1&amp;b=2" } ).to_html

    assert_match %r{<a href="https://a.example/\?a=1&amp;b=2">there</a>}, html
    assert_match %r{<a href="https://kvpb.fr">field</a>}, html
    assert_no_match "gone", html
  end

  test "a book's left and right pages each keep their own margins, and a paragraph that runs from one to the other is parted" do
    blocks = [ word_paragraph( "On page two." ), '<w:p><w:r><w:t xml:space="preserve">Begins on two, </w:t></w:r><w:r><w:lastRenderedPageBreak/><w:t>ends on three.</w:t></w:r></w:p>', '<w:sectPr><w:pgSz w:w="12240" w:h="15840"/><w:pgMar w:left="2880" w:right="1440"/></w:sectPr>' ]
    document = word( *blocks, settings: "<w:mirrorMargins/>" )

    assert_match( /class="page_1".*Begins on two.*class="page_2".*ends on three/m, document.to_html )
    assert_match( /page_1\{\n\tpadding-right: [\d.]+% !important;\n\}/, document.patch )
    assert_match( /page_2\{\n\tpadding-left: [\d.]+% !important;\n\}/, document.patch )
  end

  test "what isn't a Word file is refused, in words" do
    [ "", "not a file", "PK\x03\x04rubbish".b ].each { |bytes| assert_raises( WordDocument::Unreadable ) { WordDocument.new( bytes ).to_html } }
  end
end

#	word_document_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
