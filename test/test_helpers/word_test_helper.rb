# Word files made on the spot, as small as Word would still open them
module WordTestHelper
  NAMESPACES = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture" xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006"'.freeze
  RELATIONSHIPS = "http://schemas.openxmlformats.org/officeDocument/2006/relationships".freeze
  PAGE_BREAK = '<w:p><w:r><w:br w:type="page"/></w:r></w:p>'.freeze
  STYLES = <<~XML.freeze
    <w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:asciiTheme="minorHAnsi" w:hAnsiTheme="minorHAnsi"/><w:sz w:val="24"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after="160" w:line="278" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>
    <w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style>
    <w:style w:type="paragraph" w:styleId="Titre1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:pPr><w:spacing w:before="360" w:after="80"/><w:outlineLvl w:val="0"/></w:pPr><w:rPr><w:rFonts w:asciiTheme="majorHAnsi" w:hAnsiTheme="majorHAnsi"/><w:color w:val="0F4761"/><w:sz w:val="40"/></w:rPr></w:style>
    <w:style w:type="paragraph" w:styleId="Titre2"><w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:pPr><w:outlineLvl w:val="1"/></w:pPr><w:rPr><w:color w:val="C00000"/><w:sz w:val="32"/></w:rPr></w:style>
    <w:style w:type="paragraph" w:styleId="Citation"><w:name w:val="Quote"/><w:basedOn w:val="Normal"/><w:pPr><w:spacing w:before="160"/><w:jc w:val="center"/></w:pPr><w:rPr><w:i/><w:color w:val="404040"/></w:rPr></w:style>
    <w:style w:type="paragraph" w:styleId="Lgende"><w:name w:val="caption"/><w:basedOn w:val="Normal"/><w:rPr><w:i/><w:color w:val="0E2841"/><w:sz w:val="18"/></w:rPr></w:style>
    <w:style w:type="paragraph" w:styleId="Paragraphedeliste"><w:name w:val="List Paragraph"/><w:basedOn w:val="Normal"/><w:pPr><w:ind w:left="720"/></w:pPr></w:style>
    <w:style w:type="character" w:styleId="lev"><w:name w:val="Strong"/><w:rPr><w:b/></w:rPr></w:style>
    <w:style w:type="character" w:styleId="Lienhypertexte"><w:name w:val="Hyperlink"/><w:rPr><w:color w:val="467886"/><w:u w:val="single"/></w:rPr></w:style>
  XML
  NUMBERING = <<~XML.freeze
    <w:abstractNum w:abstractNumId="0"><w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="bullet"/><w:lvlText w:val="&#xF0B7;"/></w:lvl><w:lvl w:ilvl="1"><w:start w:val="1"/><w:numFmt w:val="lowerLetter"/><w:lvlText w:val="%2."/></w:lvl></w:abstractNum>
    <w:abstractNum w:abstractNumId="1"><w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="decimal"/><w:lvlText w:val="%1."/></w:lvl></w:abstractNum>
    <w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num><w:num w:numId="2"><w:abstractNumId w:val="1"/></w:num>
  XML

  # a paragraph of text, with its settings and those of its only run
  def word_paragraph( text, paragraph: nil, run: nil )
    "<w:p>#{ "<w:pPr>#{ paragraph }</w:pPr>" if paragraph }<w:r>#{ "<w:rPr>#{ run }</w:rPr>" if run }<w:t xml:space=\"preserve\">#{ ERB::Util.html_escape( text ) }</w:t></w:r></w:p>"
  end

  def word_file( body, styles: STYLES, settings: nil, notes: nil, links: {}, pictures: {}, properties: nil )
    related = { "rIdStyles" => [ "styles", "styles.xml" ], "rIdNumbering" => [ "numbering", "numbering.xml" ], "rIdTheme" => [ "theme", "theme/theme1.xml" ], "rIdSettings" => [ "settings", "settings.xml" ], "rIdNotes" => [ "footnotes", "footnotes.xml" ] }
    pictures.each_key { |name| related[ "rId_#{ name }" ] = [ "image", "media/#{ name }" ] }
    parts = {
      "[Content_Types].xml" => '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>',
      "_rels/.rels" => "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\"#{ RELATIONSHIPS }/officeDocument\" Target=\"word/document.xml\"/></Relationships>",
      "word/_rels/document.xml.rels" => "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">#{ related.map { |id, ( type, target )| "<Relationship Id=\"#{ id }\" Type=\"#{ RELATIONSHIPS }/#{ type }\" Target=\"#{ target }\"/>" }.join }#{ links.map { |id, address| "<Relationship Id=\"#{ id }\" Type=\"#{ RELATIONSHIPS }/hyperlink\" Target=\"#{ address }\" TargetMode=\"External\"/>" }.join }</Relationships>",
      "word/document.xml" => "<w:document #{ NAMESPACES }><w:body>#{ body }</w:body></w:document>",
      "word/styles.xml" => "<w:styles #{ NAMESPACES }>#{ styles }</w:styles>",
      "word/numbering.xml" => "<w:numbering #{ NAMESPACES }>#{ NUMBERING }</w:numbering>",
      "word/settings.xml" => "<w:settings #{ NAMESPACES }>#{ settings }</w:settings>",
      "word/footnotes.xml" => "<w:footnotes #{ NAMESPACES }>#{ notes }</w:footnotes>",
      "word/theme/theme1.xml" => "<a:theme #{ NAMESPACES }><a:themeElements><a:fontScheme><a:majorFont><a:latin typeface=\"Aptos Display\"/></a:majorFont><a:minorFont><a:latin typeface=\"Aptos\"/></a:minorFont></a:fontScheme></a:themeElements></a:theme>",
      "docProps/core.xml" => "<cp:coreProperties xmlns:cp=\"http://schemas.openxmlformats.org/package/2006/metadata/core-properties\" xmlns:dc=\"http://purl.org/dc/elements/1.1/\" xmlns:dcterms=\"http://purl.org/dc/terms/\">#{ properties }</cp:coreProperties>"
    }
    pictures.each { |name, bytes| parts[ "word/media/#{ name }" ] = bytes }
    Zip::OutputStream.write_buffer { |zip| parts.each { |name, text| zip.put_next_entry( name ); zip.write( text ) } }.string
  end
end

#	word_test_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
