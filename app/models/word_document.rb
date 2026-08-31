# A Word file (.docx): its first page, which holds nothing but information; its text, into HTML; and into CSS whatever was set in it that Word doesn't set by itself
class WordDocument
  class Unreadable < StandardError; end

  # What Word's own templates set, from 2007's to today's, on a PC and on a Mac: nobody chose any of it, so none of it goes in the patch
  FONTS_OF_WORD = [ "Calibri", "Calibri Light", "Cambria", "Aptos", "Aptos Display", "Times New Roman", "Times" ].freeze
  LINES_OF_WORD = [ 240, 259, 276, 278, 279 ].map { |line| line / 240.0 }.freeze
  MARGINS_OF_WORD = [ 1134, 1417, 1418, 1440, 1800 ].map { |margin| margin / 20.0 }.freeze
  STYLES_OF_WORD = {
    nil => { size: [ 10, 11, 12 ], after: [ 0, 8, 10 ], before: [ 0 ], line: LINES_OF_WORD, color: [ "000000" ], align: [ "left" ] },
    "heading 1" => { size: [ 14, 16, 20 ], color: %w[ 365F91 345A8A 2E74B5 2F5496 0F4761 ], before: [ 24, 12, 18 ], after: [ 0, 4 ], bold: [ true ] },
    "heading 2" => { size: [ 13, 16 ], color: %w[ 4F81BD 2E74B5 2F5496 0F4761 ], before: [ 10, 2, 8 ], after: [ 0, 4 ], bold: [ true ] },
    "heading 3" => { size: [ 12, 14 ], color: %w[ 4F81BD 1F4D78 1F3763 0F4761 ], before: [ 10, 2, 8 ], after: [ 0, 4 ], bold: [ true ] },
    "heading 4" => { color: %w[ 4F81BD 2E74B5 2F5496 0F4761 ], before: [ 10, 2, 4 ], after: [ 0, 2 ], bold: [ true ], italic: [ true ] },
    "heading 5" => { color: %w[ 243F60 2E74B5 2F5496 0F4761 ], before: [ 10, 2, 4 ], after: [ 0, 2 ] },
    "heading 6" => { color: %w[ 243F60 1F4D78 1F3763 595959 ], before: [ 10, 2 ], after: [ 0 ], italic: [ true ] },
    "heading 7" => { color: %w[ 404040 1F4D78 1F3763 595959 ], before: [ 10, 2 ], after: [ 0 ], italic: [ true ] },
    "heading 8" => { size: [ 10, 10.5 ], color: %w[ 404040 272727 ], before: [ 10, 2, 0 ], after: [ 0 ], italic: [ true ] },
    "heading 9" => { size: [ 10, 10.5 ], color: %w[ 404040 272727 ], before: [ 10, 2, 0 ], after: [ 0 ], italic: [ true ] },
    "Title" => { size: [ 26, 28 ], color: %w[ 17365D ], after: [ 0, 4, 15 ], letters: [ -0.5, 0.25 ], borders: :any },
    "Subtitle" => { size: [ 12, 14 ], color: %w[ 4F81BD 5A5A5A 595959 ], after: [ 8 ], letters: [ 0.75 ], italic: [ true ] },
    "Quote" => { color: %w[ 404040 ], before: [ 8, 10 ], after: [ 8 ], left: [ 43.2 ], right: [ 43.2 ], align: [ "center" ], italic: [ true ] },
    "Intense Quote" => { color: %w[ 4F81BD 5B9BD5 4472C4 0F4761 ], before: [ 10, 18 ], after: [ 14, 18 ], left: [ 43.2, 46.8 ], right: [ 43.2, 46.8 ], align: [ "center" ], bold: [ true ], italic: [ true ], borders: :any },
    "List Paragraph" => { left: [ 36 ] },
    "caption" => { size: [ 9 ], color: %w[ 4F81BD 44546A 0E2841 ], after: [ 10 ], bold: [ true ], italic: [ true ] },
    "footnote text" => { size: [ 10 ] },
    "Hyperlink" => { color: %w[ 0000FF 0563C1 467886 ], underline: [ "single" ] },
    "Strong" => { bold: [ true ] },
    "Emphasis" => { italic: [ true ] }
  }.freeze

  ALIGNS = { "start" => "left", "end" => "right", "both" => "justify", "distribute" => "justify", "left" => "left", "right" => "right", "center" => "center" }.freeze
  HIGHLIGHTS = { "black" => "000000", "blue" => "0000FF", "cyan" => "00FFFF", "green" => "00FF00", "magenta" => "FF00FF", "red" => "FF0000", "yellow" => "FFFF00", "white" => "FFFFFF", "darkBlue" => "000080", "darkCyan" => "008080", "darkGreen" => "008000", "darkMagenta" => "800080", "darkRed" => "800000", "darkYellow" => "808000", "darkGray" => "808080", "lightGray" => "C0C0C0" }.freeze
  LINES = { "double" => "double", "dotted" => "dotted", "dottedHeavy" => "dotted", "dash" => "dashed", "dashLong" => "dashed", "dashedHeavy" => "dashed", "wave" => "wavy", "wavyHeavy" => "wavy", "wavyDouble" => "wavy" }.freeze
  NUMBERS = { "lowerLetter" => "a", "upperLetter" => "A", "lowerRoman" => "i", "upperRoman" => "I" }.freeze
  # the typefaces the site falls back on when the one named in the file isn't on the reader's machine
  FONTS_FALLBACK = "'Arial', 'Hiragino Kaku Gothic Pro', sans-serif".freeze

  Piece = Struct.new( :html, :format )
  Block = Struct.new( :kind, :html, :classes, :list, :page )

  # address: what gives a picture of the file its address, from its name; rank: how much lower than Word's every heading is set, the page having its own above them
  def initialize( bytes, address: nil, rank: 1 )
    raise Unreadable, "An empty file." if bytes.empty?
    @parts = {}
    Zip::File.open_buffer( StringIO.new( bytes.b ) ) { |zip| zip.each { |entry| @parts[ entry.name ] = entry.get_input_stream.read if entry.file? } }
    @address = address
    @rank = rank
    @name_document = related( nil ).values.find { |target| target[ :type ] == "officeDocument" }&.fetch( :target ) || "word/document.xml"
    @body = xml( @name_document )&.at_xpath( "/document/body" )
    raise Unreadable, "No document in this file." unless @body
    @related = related( @name_document )
    @anchors = []
    @rules = {}
    @notes = []
    @counters = {}
    @styles_used = []
    take_first_page_off
  rescue Zip::Error, Zlib::Error
    raise Unreadable, "Not a Word file."
  end

  # the lines of the first page, or nothing when no break was ever set after it
  attr_reader :information

  def to_html
    @html ||= begin
      blocks = blocks_of( @body )
      blocks.shift while blocks.first&.html == ""
      blocks.pop while blocks.last&.html == ""
      @blocks = blocks
      Markdown.clean( set_pages( blocks ) + notes ).html_safe
    end
  end

  # every rule of it is made to win over the page's own, and none is written for what is Word's by default
  def patch( scope = "#article_text" )
    to_html
    rules = []
    base = unlike_word( format_of_text, nil )
    rules << rule( scope, declarations( base.slice( *RUN ) ) )
    rules << rule( "#{ scope } p", declarations( base.slice( *PARAGRAPH ) ) )
    rules << at_night( scope, base )
    @styles_used.uniq.each do |id|
      set = set_by_style( id )
      rules << rule( "#{ scope } .#{ style_class( id ) }", declarations( set ) ) << at_night( "#{ scope } .#{ style_class( id ) }", set )
    end
    @rules.each { |set, name| rules << rule( "#{ scope } .#{ name }", declarations( set ) ) << at_night( "#{ scope } .#{ name }", set ) }
    rules.concat( @rules_pages.map { |name, text| rule( name ? "#{ scope } .#{ name }" : scope, text ) } )
    rules.compact.join( "\n" )
  end

  def properties
    core = xml( "docProps/core.xml" )
    return {} unless core
    { title: core.at_xpath( "//title" )&.text.presence, author: core.at_xpath( "//creator" )&.text.presence, language: core.at_xpath( "//language" )&.text.presence, created_at: core.at_xpath( "//created" )&.text.presence, modified_at: core.at_xpath( "//modified" )&.text.presence }.compact
  end

  def picture( name )
    @parts[ @parts.keys.find { |part| part.start_with?( "word/media/" ) && File.basename( part ) == name } ]
  end

  private
    RUN = %i[ font size color bold italic underline strike caps small_caps letters stretch raise shade border ].freeze
    PARAGRAPH = %i[ align left right first before after line paper borders ].freeze

    def xml( name )
      return unless @parts[ name ]
      Nokogiri::XML( @parts[ name ] ) { |config| config.nonet.noblanks }.remove_namespaces!
    end

    def related( name )
      folder, file = name ? File.split( name ) : [ "", "" ]
      folder = "" if folder == "."
      links = xml( [ folder, "_rels", "#{ file }.rels" ].compact_blank.join( "/" ) )
      return {} unless links
      links.xpath( "//Relationship" ).to_h do |link|
        target = link[ "Target" ].to_s
        target = target.start_with?( "/" ) ? target.delete_prefix( "/" ) : File.join( *[ folder.presence, target ].compact ) unless link[ "TargetMode" ] == "External"
        [ link[ "Id" ], { type: link[ "Type" ].to_s[ %r{[^/]+\z} ], target: target } ]
      end
    end

    # The first page ends where a break was set by hand, Command and Return, whatever overflowed before it. It is read as lines, its format never
    def take_first_page_off
      ending = @body.at_xpath( ".//br[@type='page'] | ./p[position() > 1]/pPr/pageBreakBefore[not( @val='0' or @val='false' )] | ./p/pPr/sectPr[not( following::sectPr[1]/type/@val='continuous' )]" )
      return unless ending
      top = ending.ancestors.find { |node| node.parent == @body }
      former = top.xpath( "./preceding-sibling::*" ).to_a
      lines = former.flat_map { |node| lines_of( node ) }
      former.each( &:remove )
      if ending.name == "br"
        before = Nokogiri::XML::NodeSet.new( @body.document, ending.xpath( "./preceding::*[self::t or self::tab or self::br]" ).select { |node| node.ancestors.include?( top ) } )
        lines.concat( text_of( before ).split( "\n" ) )
        before.each( &:remove )
        ending.remove
        top.remove if top.name == "p" && top.xpath( ".//t | .//drawing | .//pict | .//br" ).empty?
      elsif ending.name == "sectPr"
        lines.concat( lines_of( top ) )
        top.remove
      end
      @page = 2
      @information = lines.map( &:strip ).compact_blank
    end

    def lines_of( node )
      return node.xpath( "./tr" ).map { |row| row.xpath( "./tc" ).map { |cell| lines_of( cell ).join( " " ) }.join( ": " ) } if node.name == "tbl"
      return node.xpath( "./*" ).flat_map { |child| lines_of( child ) } unless node.name == "p"
      text_of( node.xpath( ".//t[not( ancestor::del )] | .//tab[not( ancestor::pPr )] | .//br | .//cr | .//noBreakHyphen" ) ).split( "\n" )
    end

    def text_of( nodes )
      nodes.map { |node| { "tab" => "\t", "br" => "\n", "cr" => "\n", "noBreakHyphen" => "\u2011" }.fetch( node.name ) { node.text } }.join
    end

    #   f o r m a t s

    def on?( node )
      node && !%w[ 0 false off none ].include?( node[ "val" ] )
    end

    def points( value, unit = 20.0 )
      ( value.to_f / unit ).round( 2 ) if value
    end

    def color( value )
      value.upcase if value&.match?( /\A\h{6}\z/ )
    end

    def run_format( node )
      return {} unless node
      format = {}
      fonts = node.at_xpath( "./rFonts" )
      format[ :font ] = font_of_theme( fonts[ "asciiTheme" ] || fonts[ "hAnsiTheme" ] ) || fonts[ "ascii" ] || fonts[ "hAnsi" ] || fonts[ "eastAsia" ] if fonts
      format[ :size ] = points( node.at_xpath( "./sz/@val" )&.value, 2.0 )
      format[ :color ] = color( node.at_xpath( "./color/@val" )&.value )
      { bold: "b", italic: "i", caps: "caps", small_caps: "smallCaps", hidden: "vanish" }.each { |property, name| node.at_xpath( "./#{ name }" )&.then { |found| format[ property ] = on?( found ) } }
      node.at_xpath( "./strike | ./dstrike" )&.then { |found| format[ :strike ] = on?( found ) }
      node.at_xpath( "./u/@val" )&.then { |found| format[ :underline ] = found.value == "none" ? false : found.value }
      format[ :letters ] = points( node.at_xpath( "./spacing/@val" )&.value )
      format[ :stretch ] = node.at_xpath( "./w/@val" )&.value&.to_i
      format[ :raise ] = points( node.at_xpath( "./position/@val" )&.value, 2.0 )
      format[ :level ] = { "superscript" => "sup", "subscript" => "sub" }[ node.at_xpath( "./vertAlign/@val" )&.value ]
      format[ :shade ] = HIGHLIGHTS[ node.at_xpath( "./highlight/@val" )&.value ] || color( node.at_xpath( "./shd/@fill" )&.value )
      format[ :border ] = border( node.at_xpath( "./bdr" ) )
      format.compact
    end

    def paragraph_format( node )
      return {} unless node
      format = {}
      format[ :align ] = ALIGNS[ node.at_xpath( "./jc/@val" )&.value ]
      if ( room = node.at_xpath( "./ind" ) )
        format[ :left ] = points( room[ "left" ] || room[ "start" ] )
        format[ :right ] = points( room[ "right" ] || room[ "end" ] )
        format[ :first ] = room[ "hanging" ] ? -points( room[ "hanging" ] ) : points( room[ "firstLine" ] )
      end
      if ( room = node.at_xpath( "./spacing" ) )
        format[ :before ] = points( room[ "before" ] ) unless on?( { "val" => room[ "beforeAutospacing" ] || "0" } )
        format[ :after ] = points( room[ "after" ] ) unless on?( { "val" => room[ "afterAutospacing" ] || "0" } )
        format[ :line ] = %w[ exact atLeast ].include?( room[ "lineRule" ] ) ? "#{ number( points( room[ "line" ] ) ) }pt" : room[ "line" ].to_i / 240.0 if room[ "line" ]
      end
      format[ :paper ] = color( node.at_xpath( "./shd/@fill" )&.value )
      borders = node.xpath( "./pBdr/*" ).to_h { |side| [ side.name, border( side ) ] }.compact
      format[ :borders ] = borders if borders.any?
      format.compact
    end

    def border( node )
      return if node.nil? || %w[ nil none ].include?( node[ "val" ] )
      style = { "double" => "double", "dotted" => "dotted", "dashed" => "dashed", "dashSmallGap" => "dashed" }.fetch( node[ "val" ], "solid" )
      "#{ number( [ points( node[ "sz" ], 8.0 ) || 0.5, 0.25 ].max ) }pt #{ style } #{ color( node[ "color" ] )&.then { |value| rgb( value ) } || "currentColor" }"
    end

    def font_of_theme( name )
      return unless name
      @fonts_of_theme ||= xml( @related.values.find { |link| link[ :type ] == "theme" }&.fetch( :target ).to_s )&.then { |theme| { "major" => theme.at_xpath( "//majorFont/latin/@typeface" )&.value, "minor" => theme.at_xpath( "//minorFont/latin/@typeface" )&.value } } || {}
      @fonts_of_theme[ name[ /\A(major|minor)/ ] ]
    end

    def styles
      @styles ||= ( xml( @related.values.find { |link| link[ :type ] == "styles" }&.fetch( :target ).to_s )&.xpath( "/styles/style" ) || [] ).to_h do |style|
        [ style[ "styleId" ], { name: style.at_xpath( "./name/@val" )&.value.to_s, type: style[ "type" ], default: %w[ 1 true ].include?( style[ "default" ] ), former: style.at_xpath( "./basedOn/@val" )&.value, format: paragraph_format( style.at_xpath( "./pPr" ) ).merge( run_format( style.at_xpath( "./rPr" ) ) ), node: style } ]
      end
    end

    # the text as the whole document sets it, before any other style: Word's defaults for the file, then the style of a plain paragraph
    def format_of_text
      @format_of_text ||= begin
        defaults = styles_node( "docDefaults" )
        plain = styles.values.find { |style| style[ :type ] == "paragraph" && style[ :default ] }
        paragraph_format( defaults&.at_xpath( "./pPrDefault/pPr" ) ).merge( run_format( defaults&.at_xpath( "./rPrDefault/rPr" ) ) ).merge( plain ? plain[ :format ] : {} )
      end
    end

    def styles_node( name )
      xml( @related.values.find { |link| link[ :type ] == "styles" }&.fetch( :target ).to_s )&.at_xpath( "/styles/#{ name }" )
    end

    # a style with those it is based on, but the plain paragraph's, which the whole text has
    def format_of_style( id, seen = [] )
      style = styles[ id ]
      return {} if style.nil? || style[ :default ] || seen.include?( id )
      format_of_style( style[ :former ], seen + [ id ] ).merge( style[ :format ] )
    end

    # the style's name, or that of the first of Word's own it is based on
    def name_of_style( id )
      style = styles[ id ]
      return unless style && !style[ :default ]
      style[ :name ].in?( STYLES_OF_WORD.keys ) ? style[ :name ] : style[ :name ].sub( /\AHeading (\d)\z/, "heading \\1" )
    end

    def set_by_style( id )
      return {} unless styles[ id ]
      unlike_word( format_of_style( id ), name_of_style( id ) ).reject { |property, value| format_of_text[ property ] == value }
    end

    def unlike_word( format, name )
      of_word = STYLES_OF_WORD.fetch( name ) { {} }
      format.reject do |property, value|
        next true if property == :font && FONTS_OF_WORD.include?( value )
        next true if property == :line && value.is_a?( Float ) && LINES_OF_WORD.any? { |line| ( line - value ).abs < 0.001 }
        values = of_word[ property ]
        values == :any || Array( values ).include?( value )
      end
    end

    def style_class( id )
      "style_#{ styles.dig( id, :name ).to_s.parameterize( separator: "_" ).presence || id.parameterize( separator: "_" ) }"
    end

    # what was set by hand on a piece of text, over its style: the same set of values is one class wherever it comes back
    def class_for( format, former )
      set = format.reject { |property, value| former[ property ] == value || ( former[ property ].nil? && ( value == false || value == 0 ) ) }
      return if set.empty?
      @rules[ set ] ||= "set_#{ @rules.length + 1 }"
    end

    #   C S S

    def number( value )
      value.to_f.round( 3 ).to_s.delete_suffix( ".0" )
    end

    def rgb( value )
      "rgb( #{ value.scan( /../ ).map( &:hex ).join( ", " ) } )"
    end

    def rule( selector, declarations )
      return if declarations.blank?
      "#{ selector }{\n#{ declarations.map { |declaration| "\t#{ declaration } !important;\n" }.join }}"
    end

    def declarations( format )
      list = []
      list << "font-family: '#{ format[ :font ].delete( "'\\" ) }', #{ FONTS_FALLBACK }" if format[ :font ]
      list << "font-size: #{ number( format[ :size ] ) }pt" if format[ :size ]
      list << "color: #{ rgb( format[ :color ] ) }" if format[ :color ]
      list << "font-weight: #{ format[ :bold ] ? "bold" : "normal" }" unless format[ :bold ].nil?
      list << "font-style: #{ format[ :italic ] ? "italic" : "normal" }" unless format[ :italic ].nil?
      line = [ ( "underline" if format[ :underline ] ), ( "line-through" if format[ :strike ] ), LINES[ format[ :underline ] ] ].compact.join( " " )
      list << "text-decoration: #{ line.presence || "none" }" if format.key?( :underline ) || format.key?( :strike )
      list << "text-transform: #{ format[ :caps ] ? "uppercase" : "none" }" unless format[ :caps ].nil?
      list << "font-variant-caps: #{ format[ :small_caps ] ? "small-caps" : "normal" }" unless format[ :small_caps ].nil?
      list << "letter-spacing: #{ number( format[ :letters ] ) }pt" if format[ :letters ]
      list << "font-stretch: #{ format[ :stretch ] }%" if format[ :stretch ]
      list << "vertical-align: #{ number( format[ :raise ] ) }pt" if format[ :raise ]
      list << "background-color: #{ rgb( format[ :shade ] || format[ :paper ] ) }" if format[ :shade ] || format[ :paper ]
      list << "color: #{ rgb( dark?( format[ :shade ] || format[ :paper ] ) ? "FFFFFF" : "000000" ) }" if ( format[ :shade ] || format[ :paper ] ) && format[ :color ].nil?
      list << "border: #{ format[ :border ] }" if format[ :border ]
      list << "text-align: #{ format[ :align ] }" if format[ :align ]
      # from the edges of the text's column, which the stylesheet knows
      list << "--left: #{ number( format[ :left ] ) }pt" if format[ :left ]
      list << "--right: #{ number( format[ :right ] ) }pt" if format[ :right ]
      list << "text-indent: #{ number( format[ :first ] ) }pt" if format[ :first ]
      list << "margin-top: #{ number( format[ :before ] ) }pt" if format[ :before ]
      list << "margin-bottom: #{ number( format[ :after ] ) }pt" if format[ :after ]
      # a line is 1.15 times as high as Arial's letters when it is single
      list << "line-height: #{ format[ :line ].is_a?( String ) ? format[ :line ] : number( format[ :line ] * 1.15 ) }" if format[ :line ]
      ( format[ :borders ] || {} ).each { |side, border| list << "border-#{ side }: #{ border }" if %w[ top right bottom left ].include?( side ) }
      list << "padding: 0.25em" if format[ :borders ]&.key?( "left" )
      list
    end

    def dark?( value )
      red, green, blue = value.scan( /../ ).map( &:hex )
      0.299 * red + 0.587 * green + 0.114 * blue < 128
    end

    # a colour chosen on white paper is lightened by night, unless it has a background of its own
    def at_night( selector, format )
      return if format[ :color ].nil? || format[ :shade ] || format[ :paper ]
      ":root[data-theme=\"dark\"] #{ selector }{\n\tcolor: oklch( from #{ rgb( format[ :color ] ) } max( l, 0.75 ) c h ) !important;\n}"
    end

    #   t h e   t e x t

    def escape( text )
      ERB::Util.html_escape( text ).to_s
    end

    def blocks_of( parent )
      parent.xpath( "./*" ).flat_map do |node|
        case node.name
        when "p" then paragraph( node )
        when "tbl" then [ Block.new( :table, table( node ), [], nil, page_format ) ]
        when "sdt" then blocks_of( node.at_xpath( "./sdtContent" ) || node )
        when "ins", "customXml", "smartTag" then blocks_of( node )
        else []
        end
      end
    end

    def paragraph( node )
      settings = node.at_xpath( "./pPr" )
      style = settings&.at_xpath( "./pStyle/@val" )&.value
      name = name_of_style( style )
      @style = format_of_text.merge( format_of_style( style ) )
      turn_page if on?( settings&.at_xpath( "./pageBreakBefore" ) )
      parts = parts_of( node )
      format = paragraph_format( settings )
      list = list_of( settings, style )
      format = format.except( :left, :first ) if list
      if style && styles[ style ] && !styles[ style ][ :default ] && set_by_style( style ).any?
        @styles_used << style
        style_name = style_class( style )
      end
      classes = [ style_name, class_for( format, @style ) ].compact
      kind = kind_of( name, settings, style )
      blocks = parts.map { |page, pieces| block( kind, pieces, classes, list, page ) }
      new_section if settings&.at_xpath( "./sectPr" )
      blocks
    end

    def kind_of( name, settings, style )
      level = name.to_s[ /\Aheading (\d)\z/, 1 ]&.to_i
      level ||= ( settings&.at_xpath( "./outlineLvl/@val" ) || styles.dig( style, :node )&.at_xpath( "./pPr/outlineLvl/@val" ) )&.value&.to_i&.then { |outline| outline + 1 if outline < 9 }
      return "h#{ [ level + @rank, 6 ].min }".to_sym if level
      { "Title" => :h1, "Subtitle" => :subtitle, "Quote" => :quote, "Intense Quote" => :quote, "caption" => :caption, "HTML Preformatted" => :pre }.fetch( name, :p )
    end

    def block( kind, pieces, classes, list, page )
      html = merged( pieces ).strip
      kind = :figure if kind == :p && html.match?( /\A(?:<img [^>]*>\s*)+\z/ )
      Block.new( kind, html, classes, list, page )
    end

    # the runs of a paragraph, by the page each of them is on
    def parts_of( node )
      @parts_of_paragraph = [ [ page_format, [] ] ]
      @fields = []
      runs( node, node )
      @parts_of_paragraph.chunk_while { |former, latter| former[ 0 ] == latter[ 0 ] }.map { |parts| [ parts[ 0 ][ 0 ], parts.flat_map( &:last ) ] }
    end

    def add( html, format = {} )
      @text_on_page = true
      ( @fields.last&.fetch( :pieces ) || @parts_of_paragraph.last[ 1 ] ) << Piece.new( html, format )
    end

    def runs( node, paragraph )
      node.xpath( "./*" ).each do |child|
        case child.name
        when "r" then run( child, paragraph )
        when "hyperlink"
          pieces = inside { runs( child, paragraph ) }
          address = @related.dig( child[ "id" ], :target ) || ( "##{ child[ "anchor" ] }" if child[ "anchor" ] )
          add( linked( address, merged( pieces ) ) )
        when "fldSimple"
          pieces = inside { runs( child, paragraph ) }
          add( linked( address_of_field( child[ "instr" ] ), merged( pieces ) ) )
        when "ins", "smartTag", "sdt", "sdtContent", "customXml", "dir", "bdo" then runs( child, paragraph )
        when "bookmarkStart" then add( "<a id=\"#{ escape( child[ "name" ] ) }\"></a>" ) if anchors_called.include?( child[ "name" ] )
        when "oMath", "oMathPara" then add( escape( child.xpath( ".//t" ).map( &:text ).join ) )
        end
      end
    end

    def inside
      @fields << { pieces: [] }
      yield
      @fields.pop[ :pieces ]
    end

    def linked( address, html )
      address ? "<a href=\"#{ escape( address ) }\">#{ html }</a>" : html
    end

    def address_of_field( text )
      match = text.to_s.match( /HYPERLINK\s+(\\l\s+)?"([^"]+)"/ )
      "#{ "#" if match[ 1 ] }#{ match[ 2 ] }" if match
    end

    def anchors_called
      @anchors_called ||= @body.xpath( ".//hyperlink/@anchor" ).map( &:value ) + @body.xpath( ".//instrText" ).filter_map { |text| text.text[ /HYPERLINK\s+\\l\s+"([^"]+)"/, 1 ] }
    end

    def run( node, paragraph )
      settings = node.at_xpath( "./rPr" )
      style = settings&.at_xpath( "./rStyle/@val" )&.value
      set = set_by_style( style ).slice( *RUN, :level )
      direct = run_format( settings )
      return if direct[ :hidden ]
      # a style of letters that only makes them bold or italic, Strong or Emphasis, is the letters' own weight or slope
      format = format_of_style( style ).slice( :bold, :italic ).merge( set ).merge( direct )
      node.xpath( "./*" ).each do |child|
        case child.name
        when "t" then add( escape( child.text ), format )
        when "tab", "ptab" then add( "<span class=\"tab\">\t</span>", format )
        when "cr" then add( "<br>", format )
        when "br" then child[ "type" ] == "page" ? turn_page( paragraph ) : add( "<br>", format )
        when "lastRenderedPageBreak" then turn_page( paragraph ) if @text_on_page
        when "noBreakHyphen" then add( "\u2011", format )
        when "softHyphen" then add( "\u00AD", format )
        when "sym" then add( symbol( child ), format )
        when "drawing", "pict", "object" then draw( child )
        when "AlternateContent" then ( child.at_xpath( "./Choice//drawing" ) || child.at_xpath( "./Fallback//pict" ) )&.then { |found| draw( found ) }
        when "footnoteReference", "endnoteReference" then add( call_note( child.name.delete_suffix( "Reference" ), child[ "id" ] ) )
        when "fldChar" then field( child[ "fldCharType" ] )
        when "instrText" then @fields.last[ :instruction ] << child.text if @fields.last&.key?( :instruction )
        end
      end
    end

    def field( type )
      if type == "begin"
        @fields << { instruction: +"", pieces: [] }
      elsif type == "separate"
        @fields.last&.fetch( :pieces )&.clear
      elsif type == "end" && @fields.last&.key?( :instruction )
        field = @fields.pop
        address = address_of_field( field[ :instruction ] )
        address ? add( linked( address, merged( field[ :pieces ] ) ) ) : field[ :pieces ].each { |piece| add( piece.html, piece.format ) }
      end
    end

    # Word keeps the letters of its symbol fonts in a private range, where no other typeface has any
    def symbol( node )
      code = node[ "char" ].to_s.hex
      { 0xF0B7 => "•", 0xF0A7 => "▪", 0xF0E0 => "→", 0xF0DF => "←", 0xF0FC => "✓", 0xF0FB => "✗", 0xF04A => "☺" }[ code ] || ( code.between?( 0xE000, 0xF8FF ) ? "" : escape( [ code ].pack( "U" ) ) )
    end

    TAGS = { bold: "strong", italic: "em", strike: "del" }.freeze

    # one set of tags for all the pieces that follow each other in the same format, however many runs Word cut them in
    def merged( pieces )
      pieces.chunk_while { |former, latter| former.format == latter.format }.map { |group| tagged( group.map( &:html ).join, group[ 0 ].format ) }.join
    end

    def tagged( html, format )
      return html if html.strip.empty? && format.except( :underline, :strike, :shade ).any?
      style = @style || {}
      tags = TAGS.filter_map { |property, tag| tag if format[ property ] && !style[ property ] }
      tags << "u" if format[ :underline ] == "single" && !style[ :underline ]
      tags << format[ :level ] if format[ :level ]
      left = format.except( :level, :hidden )
      TAGS.each_key { |property| left.delete( property ) if format[ property ] }
      left.delete( :underline ) if format[ :underline ] == "single"
      name = class_for( left, style )
      html = "<span class=\"#{ name }\">#{ html }</span>" if name
      tags.reverse.reduce( html ) { |inside, tag| "<#{ tag }>#{ inside }</#{ tag }>" }
    end

    def draw( node )
      boxes = node.xpath( ".//txbxContent" )
      return boxes.each { |box| add( box.xpath( "./p" ).map { |line| merged( inside { runs( line, line ) } ) }.join( "<br>" ) ) } if boxes.any?
      link = node.at_xpath( ".//blip/@embed" ) || node.at_xpath( ".//imagedata/@id" )
      target = @related.dig( link&.value, :target )
      return unless target
      name = File.basename( target )
      words = node.at_xpath( ".//docPr" )&.then { |about| about[ "descr" ].presence || about[ "title" ] }
      size = node.at_xpath( ".//extent" )
      side = node.at_xpath( ".//anchor/positionH/align" )&.text
      width = " width=\"#{ ( size[ "cx" ].to_f / 9525 ).round }\" height=\"#{ ( size[ "cy" ].to_f / 9525 ).round }\"" if size
      add( "<img src=\"#{ escape( @address ? @address.call( name ) : name ) }\" alt=\"#{ escape( words ) }\"#{ width }#{ " class=\"float_#{ side }\"" if %w[ left right ].include?( side ) }>" )
    end

    #   l i s t s

    def list_of( settings, style )
      numbers = settings&.at_xpath( "./numPr" )
      id = numbers&.at_xpath( "./numId/@val" )&.value
      level = numbers&.at_xpath( "./ilvl/@val" )&.value
      seen = []
      while id.nil? && style && !seen.include?( style )
        seen << style
        id = styles.dig( style, :node )&.at_xpath( "./pPr/numPr/numId/@val" )&.value
        level ||= styles.dig( style, :node )&.at_xpath( "./pPr/numPr/ilvl/@val" )&.value
        style = styles.dig( style, :former )
      end
      return if id.nil? || id == "0"
      level = level.to_i
      about = numbering( id, level )
      return unless about
      @counters[ id ] ||= {}
      @counters[ id ].delete_if { |former, _| former > level }
      count = @counters[ id ][ level ] = @counters[ id ].fetch( level, about[ :start ] - 1 ) + 1
      { id: id, level: level, number: count }.merge( about )
    end

    def numbering( id, level )
      @numbering ||= xml( @related.values.find { |link| link[ :type ] == "numbering" }&.fetch( :target ).to_s )
      return unless @numbering
      numbers = @numbering.at_xpath( "/numbering/num[@numId='#{ id }']" )
      over = numbers&.at_xpath( "./lvlOverride[@ilvl='#{ level }']" )
      found = over&.at_xpath( "./lvl" ) || @numbering.at_xpath( "/numbering/abstractNum[@abstractNumId='#{ numbers&.at_xpath( "./abstractNumId/@val" )&.value }']/lvl[@ilvl='#{ level }']" )
      return unless found
      { type: found.at_xpath( "./numFmt/@val" )&.value || "decimal", start: ( over&.at_xpath( "./startOverride/@val" ) || found.at_xpath( "./start/@val" ) )&.value&.to_i || 1, text: found.at_xpath( "./lvlText/@val" )&.value.to_s }
    end

    def lists( blocks )
      html = +""
      open = []
      blocks.each do |block|
        list = block.list
        html << "</li>\n</#{ open.pop[ :tag ] }>\n" while open.any? && ( open.last[ :level ] > list[ :level ] || ( open.last[ :level ] == list[ :level ] && open.last[ :id ] != list[ :id ] ) )
        if open.any? && open.last[ :level ] == list[ :level ]
          html << "</li>\n"
        else
          tag = list[ :type ] == "bullet" || list[ :type ] == "none" ? "ul" : "ol"
          type = " type=\"#{ NUMBERS[ list[ :type ] ] }\"" if NUMBERS[ list[ :type ] ]
          start = " start=\"#{ list[ :number ] }\"" if tag == "ol" && list[ :number ] != 1
          html << "<#{ tag }#{ type }#{ start }>\n"
          open << list.merge( tag: tag )
        end
        html << "<li#{ classes( block.classes ) }>#{ block.html }"
      end
      html << "</li>\n</#{ open.pop[ :tag ] }>\n" while open.any?
      html
    end

    #   t a b l e s

    def table( node )
      former = @style
      rows = node.xpath( "./tr" )
      html = rows.map do |row|
        column = 0
        cells = row.xpath( "./tc" ).map do |cell|
          settings = cell.at_xpath( "./tcPr" )
          width = ( settings&.at_xpath( "./gridSpan/@val" )&.value || 1 ).to_i
          place = column
          column += width
          merge = settings&.at_xpath( "./vMerge" )
          next if merge && merge[ "val" ] != "restart"
          height = merge ? height_of_cell( row, place ) : 1
          shade = color( settings&.at_xpath( "./shd/@fill" )&.value )
          tag = on?( row.at_xpath( "./trPr/tblHeader" ) ) ? "th" : "td"
          name = class_for( { shade: shade }.compact, {} )
          "<#{ tag }#{ " colspan=\"#{ width }\"" if width > 1 }#{ " rowspan=\"#{ height }\"" if height > 1 }#{ classes( [ name ] ) }>#{ cell_html( cell ) }</#{ tag }>"
        end
        "<tr>#{ cells.join }</tr>\n"
      end
      @style = former
      "<table>\n#{ html.join }</table>"
    end

    def cell_html( cell )
      blocks = blocks_of( cell )
      blocks.length == 1 && blocks[ 0 ].kind == :p && blocks[ 0 ].classes.empty? && blocks[ 0 ].list.nil? ? blocks[ 0 ].html : flow( blocks )
    end

    def height_of_cell( row, place )
      height = 1
      while ( row = row.at_xpath( "./following-sibling::tr[1]" ) )
        column = 0
        below = row.xpath( "./tc" ).find do |cell|
          found = column == place
          column += ( cell.at_xpath( "./tcPr/gridSpan/@val" )&.value || 1 ).to_i
          found
        end
        merge = below&.at_xpath( "./tcPr/vMerge" )
        break unless merge && merge[ "val" ] != "restart"
        height += 1
      end
      height
    end

    #   n o t e s

    def call_note( kind, id )
      @notes << [ kind, id ] unless @notes.include?( [ kind, id ] )
      number = @notes.index( [ kind, id ] ) + 1
      "<sup><a id=\"footnote-called-#{ number }\" href=\"#footnote-#{ number }\">#{ number }</a></sup>"
    end

    def notes
      return "" if @notes.empty?
      list = @notes.each_with_index.map do |( kind, id ), i|
        name = @related.values.find { |link| link[ :type ] == "#{ kind }s" }&.fetch( :target ).to_s
        note = xml( name )&.at_xpath( "/#{ kind }s/#{ kind }[@id='#{ id }']" )
        "<li id=\"footnote-#{ i + 1 }\">#{ note ? flow( blocks_of( note ) ).strip.sub( %r{(</p>)?\z}, " <a href=\"#footnote-called-#{ i + 1 }\">↩</a>\\1" ) : "" }</li>\n"
      end
      "<section class=\"footnotes\">\n<ol>\n#{ list.join }</ol>\n</section>\n"
    end

    #   p a g e s

    # The page a text is on counts when the format changes with the page: the margins of a book, which aren't the same on its left pages and on its right ones, or those of one section only
    def turn_page( paragraph = nil )
      @page = ( @page || 1 ) + 1
      @text_on_page = false
      @parts_of_paragraph << [ page_format, [] ] if paragraph
    end

    def new_section
      @section = ( @section || 0 ) + 1
      following = sections[ @section ]
      turn_page unless following.nil? || following.at_xpath( "./type/@val" )&.value == "continuous"
    end

    def sections
      @sections ||= @body.xpath( ".//sectPr" ).to_a
    end

    def page_format
      section = sections[ @section || 0 ]
      return {} unless section
      margins = section.at_xpath( "./pgMar" )
      columns = section.at_xpath( "./cols" )
      width = points( section.at_xpath( "./pgSz/@w" )&.value ) || 612
      format = {}
      if margins
        left, right = points( margins[ "left" ] || margins[ "start" ] ).to_f, points( margins[ "right" ] || margins[ "end" ] ).to_f
        gutter = points( margins[ "gutter" ] ).to_f
        left, right = right, left if mirrored? && ( @page || 1 ).even?
        mirrored? && ( @page || 1 ).even? ? right += gutter : left += gutter
        unless MARGINS_OF_WORD.include?( left ) && MARGINS_OF_WORD.include?( right )
          format[ :left ] = share( left, width )
          format[ :right ] = share( right, width )
        end
      end
      format[ :columns ] = [ columns[ "num" ].to_i, share( points( columns[ "space" ] ).to_f + 72, width ) ] if columns && columns[ "num" ].to_i > 1
      format.reject { |_, value| value == 0 }
    end

    # a margin as a share of the text's width, an inch of it being the page's own
    def share( margin, width )
      ( [ margin - 72, 0 ].max / ( width - 144 ) * 100 ).round( 2 )
    end

    def mirrored?
      return @mirrored unless @mirrored.nil?
      settings = xml( @related.values.find { |link| link[ :type ] == "settings" }&.fetch( :target ).to_s )
      @mirrored = on?( settings&.at_xpath( "/settings/mirrorMargins" ) ) || false
    end

    def set_pages( blocks )
      formats = blocks.map( &:page ).uniq
      @rules_pages = {}
      if formats.length <= 1
        @rules_pages[ nil ] = page_declarations( formats[ 0 ] || {} )
        return flow( blocks )
      end
      blocks.chunk_while { |former, latter| former.page == latter.page }.map do |group|
        next flow( group ) if group[ 0 ].page.empty?
        name = "page_#{ formats.reject( &:empty? ).index( group[ 0 ].page ) + 1 }"
        @rules_pages[ name ] = page_declarations( group[ 0 ].page )
        "<div class=\"#{ name }\">\n#{ flow( group ) }</div>\n"
      end.join
    end

    def page_declarations( format )
      list = []
      list << "padding-left: #{ number( format[ :left ] ) }%" if format[ :left ]
      list << "padding-right: #{ number( format[ :right ] ) }%" if format[ :right ]
      list << "columns: #{ format[ :columns ][ 0 ] }" << "column-gap: #{ number( format[ :columns ][ 1 ] ) }%" if format[ :columns ]
      list
    end

    def classes( names )
      names = names.compact
      names.any? ? " class=\"#{ names.join( " " ) }\"" : ""
    end

    def flow( blocks )
      blocks = blocks.chunk_while { |former, latter| former.list && latter.list }.map { |group| group[ 0 ].list ? lists( group ) : group.map { |block| whole( block ) } }.flatten
      # the caption of a picture belongs with it
      blocks.join.gsub( %r{</figure>\n<figcaption}, "<figcaption" ).gsub( %r{(<figure[^>]*>(?:(?!</figure>|<figcaption).)*<figcaption[^>]*>(?:(?!</figcaption>).)*</figcaption>)\n}m, "\\1</figure>\n" )
    end

    def whole( block )
      return "" if block.html.empty?
      return "#{ block.html }\n" if block.kind == :table
      return "<blockquote#{ classes( block.classes ) }><p>#{ block.html }</p></blockquote>\n" if block.kind == :quote
      return "<figcaption#{ classes( block.classes ) }>#{ block.html }</figcaption>\n" if block.kind == :caption
      return "<p#{ classes( [ "subtitle", *block.classes ] ) }>#{ block.html }</p>\n" if block.kind == :subtitle
      name = " id=\"#{ escape( Markdown.anchor( Nokogiri::HTML5.fragment( block.html ).text, @anchors ) ) }\"" if block.kind.start_with?( "h" )
      "<#{ block.kind }#{ name }#{ classes( block.classes ) }>#{ block.html }</#{ block.kind }>\n"
    end
end

#	word_document.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
