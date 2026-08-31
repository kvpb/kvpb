# Markdown as GitHub extends it, into HTML: for the journal's articles and the read-me files of the code. Ruby's own (RDoc::Markdown) flattens a list inside a list indented by two spaces and cuts a picture's title at its first word
class Markdown
  TAGS = %w[ h1 h2 h3 h4 h5 h6 p br hr em strong b i del s u sup sub code pre kbd samp var blockquote ul ol li dl dt dd table thead tbody tfoot tr th td a img picture source figure figcaption div span details summary input section small mark q cite abbr ins time center ].freeze
  ATTRIBUTES = %w[ href src srcset media alt title width height align valign colspan rowspan start type checked disabled id class lang open datetime cite ].freeze
  TAGS_BLOCK = %w[ address article aside blockquote center details dialog dd div dl dt fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6 header hr li main nav ol p pre section summary table tbody td tfoot th thead tr ul ].freeze
  ALERTS = %w[ note tip important warning caution ].freeze

  FENCE = /\A( {0,3})(`{3,}|~{3,})[ \t]*([^`]*)\z/
  HEADING = /\A {0,3}(\#{1,6})(?:[ \t]+(.*?))?(?:[ \t]+#+)?[ \t]*\z/
  UNDERLINE = /\A {0,3}(=+|-+)[ \t]*\z/
  RULE = /\A {0,3}(?:(?:\*[ \t]*){3,}|(?:-[ \t]*){3,}|(?:_[ \t]*){3,})\z/
  ITEM = /\A( {0,3})([-+*]|\d{1,9}[.)])(?:([ \t]+)(.*))?\z/
  QUOTE = /\A {0,3}> ?(.*)\z/
  INDENTED = /\A(?: {4}| {0,3}\t)/
  SIDES = /\A {0,3}\|?[ \t]*:?-+:?[ \t]*(?:\|[ \t]*:?-+:?[ \t]*)*\|?[ \t]*\z/
  HTML = %r{\A {0,3}(?:<!--|<(?:script|style|textarea)\b|</?(?:#{ TAGS_BLOCK.join( "|" ) })(?=[\s/>]|\z))}i
  FOOTNOTE = /\A {0,3}\[\^([^\]\s]+)\]:[ \t]*(.*)\z/
  REFERENCE = /\A {0,3}\[([^\]^][^\]]*)\]:[ \t]*<?(\S+?)>?(?:[ \t]+["'(](.*)["')])?[ \t]*\z/

  WORDS_BRACKETED = /(?:[^\[\]]|\[[^\[\]]*\])*/
  ADDRESS = /\(\s*(?:<([^<>\n]*)>|((?:[^\s()]|\([^\s()]*\))*))(?:\s+(?:"([^"]*)"|'([^']*)'|\(([^()]*)\)))?\s*\)/
  TAG = %r{<!--.*?-->|</?[a-zA-Z][\w-]*(?:\s+[a-zA-Z_:@][\w:.@-]*(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s"'=<>`]+))?)*\s*/?>}m

  attr_reader :headings

  # address: what an address written in the text becomes, a picture's or a link's;
  # code: what draws a block of code, its language given;
  # rank: how much lower every title is set, the page having its own above them;
  # language: that of the text, for its quotation marks and its dashes to be printed as it prints them, and left as they were typed without it
  def initialize( text, address: nil, code: nil, rank: 0, language: nil )
    @text = text.to_s.dup.force_encoding( "UTF-8" ).scrub.delete_prefix( "\uFEFF" ).gsub( /\r\n?/, "\n" )
    @address = address
    @code = code
    @rank = rank
    @language = language
    @headings = []
    @anchors = []
    @references = {}
    @footnotes = {}
    @footnotes_called = []
  end

  def to_html
    html = blocks( without_definitions( @text.split( "\n", -1 ) ) )
    html << footnotes if @footnotes_called.any?
    html = RubyPants.new( html, [ :quotes, :oldschool ], Manuscript::QUOTES.fetch( @language, {} ) ).to_html if @language
    addressed( self.class.clean( html ) )
  end

  # only what a page of text needs gets through, whoever wrote it
  def self.clean( html )
    Rails::HTML5::SafeListSanitizer.new.sanitize( html, tags: TAGS, attributes: ATTRIBUTES ).to_s
  end

  # the name a title is linked by, as GitHub makes it: its words in lower case, dashes between them, and a number when it was already taken
  def self.anchor( text, anchors )
    name = base = text.downcase.gsub( /[^[:word:]\- ]/, "" ).strip.tr( " ", "-" )
    number = 0
    name = "#{ base }-#{ number += 1 }" while anchors.include?( name )
    anchors << name
    name
  end

  private
    # the footnotes and the addresses defined apart from the text are taken out of it first, wherever they stand
    def without_definitions( lines )
      lines_kept = []
      fence = nil
      until lines.empty?
        line = lines.shift
        if fence
          fence = nil if closes?( line, fence )
          lines_kept << line
        elsif ( match = line.match( FENCE ) )
          fence = match[ 2 ]
          lines_kept << line
        elsif ( match = line.match( FOOTNOTE ) )
          text = [ match[ 2 ] ]
          text << lines.shift.sub( INDENTED, "" ) while lines.first&.match?( INDENTED )
          @footnotes[ match[ 1 ].downcase ] = text
        elsif ( match = line.match( REFERENCE ) )
          @references[ match[ 1 ].squish.downcase ] ||= [ match[ 2 ], match[ 3 ] ]
        else
          lines_kept << line
        end
      end
      lines_kept
    end

    def closes?( line, fence )
      line.match?( /\A {0,3}#{ Regexp.escape( fence[ 0 ] ) }{#{ fence.length },}[ \t]*\z/ )
    end

    def blocks( lines, tight: false )
      lines = lines.dup
      html = +""
      until lines.empty?
        if lines.first.strip.empty?
          lines.shift
        elsif lines.first.match?( FENCE )
          html << fence( lines )
        elsif ( match = lines.first.match( HEADING ) )
          lines.shift
          html << heading( match[ 1 ].length, match[ 2 ].to_s )
        elsif lines.first.match?( RULE )
          lines.shift
          html << "<hr>\n"
        elsif lines.first.match?( QUOTE )
          html << quote( lines )
        elsif lines.first.match?( ITEM )
          html << list( lines )
        elsif lines.first.match?( INDENTED )
          html << indented_code( lines )
        elsif lines.first.match?( HTML )
          html << written_html( lines )
        elsif starts_table?( lines )
          html << table( lines )
        else
          html << paragraph( lines, tight )
        end
      end
      html
    end

    # whether a line ends the paragraph it follows
    def starts_block?( line )
      item = line.match( ITEM )
      return true if item && item[ 4 ].present? && ( item[ 2 ].length == 1 || item[ 2 ].to_i == 1 )
      line.match?( FENCE ) || line.match?( HEADING ) || line.match?( RULE ) || line.match?( QUOTE ) || line.match?( HTML )
    end

    def starts_table?( lines )
      lines[ 0 ].include?( "|" ) && lines[ 1 ].to_s.include?( "-" ) && lines[ 1 ].match?( SIDES ) && cells( lines[ 0 ] ).length == cells( lines[ 1 ] ).length
    end

    def fence( lines )
      match = lines.shift.match( FENCE )
      text = []
      until lines.empty?
        line = lines.shift
        break if closes?( line, match[ 2 ] )
        text << line.sub( /\A {0,#{ match[ 1 ].length }}/, "" )
      end
      draw_code( text.join( "\n" ), match[ 3 ].strip[ /\A[^\s{]+/ ] )
    end

    def indented_code( lines )
      text = []
      text << lines.shift.sub( INDENTED, "" ) while lines.first && ( lines.first.match?( INDENTED ) || lines.first.strip.empty? )
      draw_code( text.join( "\n" ).sub( /\s+\z/, "" ), nil )
    end

    def draw_code( text, language )
      "<pre#{ " lang=\"#{ escape( language ) }\"" if language }><code>#{ @code ? @code.call( text, language ) : escape( text ) }</code></pre>\n"
    end

    def heading( level, text )
      words = inline( text )
      name = self.class.anchor( Nokogiri::HTML5.fragment( words ).text, @anchors )
      @headings << { level: level, name: name, html: words }
      rank = [ level + @rank, 6 ].min
      "<h#{ rank } id=\"#{ escape( name ) }\">#{ words }</h#{ rank }>\n"
    end

    def quote( lines )
      text = []
      while lines.first.present? && ( lines.first.match?( QUOTE ) || !starts_block?( lines.first ) )
        line = lines.shift
        text << ( line.match( QUOTE )&.[]( 1 ) || line )
      end
      alert = text.first[ /\A\[!(\w+)\]\s*\z/, 1 ].to_s.downcase
      return "<blockquote>\n#{ blocks( text ) }</blockquote>\n" unless ALERTS.include?( alert )
      "<blockquote class=\"alert alert_#{ alert }\">\n<p class=\"alert_title\">#{ alert.capitalize }</p>\n#{ blocks( text.drop( 1 ) ) }</blockquote>\n"
    end

    def list( lines )
      mark = lines.first.match( ITEM )[ 2 ]
      items = []
      loose = false
      while ( match = lines.first&.match( ITEM ) ) && match[ 2 ][ -1 ] == mark[ -1 ] && !lines.first.match?( RULE )
        text, parted = item_lines( lines, match )
        parted ||= text.last.to_s.strip.empty? && lines.first&.match( ITEM )&.[]( 2 )&.end_with?( mark[ -1 ] ) if text.length > 1
        loose ||= parted
        items << text
      end
      html = items.map { |text| item( text, !loose ) }.join
      return "<ul>\n#{ html }</ul>\n" if mark.length == 1
      "<ol#{ " start=\"#{ mark.to_i }\"" if mark.to_i != 1 }>\n#{ html }</ol>\n"
    end

    # the lines of an item, set back to its own margin, and whether a blank line parts what it holds
    def item_lines( lines, match )
      lines.shift
      room = match[ 3 ].to_s.gsub( "\t", "    " ).length
      width = match[ 1 ].length + match[ 2 ].length + ( room.between?( 1, 4 ) ? room : 1 )
      text = [ ( room > 4 ? " " * ( room - 1 ) : "" ) + match[ 4 ].to_s ]
      parted = false
      until lines.empty?
        line = lines.first.sub( /\A[ \t]*/ ) { |margin| margin.gsub( "\t", "    " ) }
        if line.strip.empty?
          text << ""
        elsif line[ /\A */ ].length >= width
          line = line[ width.. ]
          parted ||= text.last == "" && !line.match?( /\A / ) && !line.match?( ITEM )
          text << line
        elsif text.last == "" || starts_block?( line ) || line.match?( ITEM )
          break
        else
          text << line.lstrip
        end
        lines.shift
      end
      [ text, parted ]
    end

    def item( text, tight )
      task = text.first.match( /\A\[([ xX])\][ \t]+(.*)\z/ )
      return "<li>#{ blocks( text, tight: tight ).strip }</li>\n" unless task
      "<li class=\"task\"><input type=\"checkbox\" disabled#{ " checked" unless task[ 1 ] == " " }> #{ blocks( [ task[ 2 ] ] + text.drop( 1 ), tight: true ).strip }</li>\n"
    end

    def written_html( lines )
      ending = %r{-->} if lines.first.match?( /\A {0,3}<!--/ )
      ending ||= lines.first[ /\A {0,3}<(pre|script|style|textarea)\b/i, 1 ]&.then { |tag| %r{</#{ tag }>}i }
      text = []
      until lines.empty?
        break if ending.nil? && lines.first.strip.empty?
        text << lines.shift
        break if ending && text.last.match?( ending )
      end
      "#{ text.join( "\n" ) }\n"
    end

    def cells( line )
      line.strip.delete_prefix( "|" ).sub( /(?<!\\)\|\z/, "" ).split( /(?<!\\)\|/, -1 ).map { |cell| cell.strip.gsub( "\\|", "|" ) }
    end

    def table( lines )
      heads = cells( lines.shift )
      sides = cells( lines.shift ).map do |side|
        next "center" if side.start_with?( ":" ) && side.end_with?( ":" )
        side.end_with?( ":" ) ? "right" : ( "left" if side.start_with?( ":" ) )
      end
      rows = []
      rows << cells( lines.shift ) while lines.first.present? && !starts_block?( lines.first )
      body = rows.map { |row| row( row.first( heads.length ), sides, "td", heads.length ) }.join
      "<table>\n<thead>\n#{ row( heads, sides, "th", heads.length ) }</thead>\n#{ "<tbody>\n#{ body }</tbody>\n" if rows.any? }</table>\n"
    end

    def row( cells, sides, tag, count )
      "<tr>#{ Array.new( count ) { |i| "<#{ tag }#{ " align=\"#{ sides[ i ] }\"" if sides[ i ] }>#{ inline( cells[ i ].to_s ) }</#{ tag }>" }.join }</tr>\n"
    end

    def paragraph( lines, tight )
      text = [ lines.shift ]
      while lines.first.present?
        if ( match = lines.first.match( UNDERLINE ) )
          lines.shift
          return heading( match[ 1 ].start_with?( "=" ) ? 1 : 2, text.map( &:strip ).join( "\n" ) )
        end
        break if starts_block?( lines.first ) || starts_table?( lines )
        text << lines.shift
      end
      words = inline( text.map( &:lstrip ).join( "\n" ).rstrip )
      tight ? "#{ words }\n" : "<p>#{ words }</p>\n"
    end

    def footnotes
      notes = +""
      # a footnote may call another one
      @footnotes_called.each_with_index do |name, i|
        notes << "<li id=\"footnote-#{ i + 1 }\">#{ blocks( @footnotes[ name ] ).strip.sub( %r{(</p>)?\z}, " <a href=\"#footnote-called-#{ i + 1 }\">↩</a>\\1" ) }</li>\n"
      end
      "<section class=\"footnotes\">\n<ol>\n#{ notes }</ol>\n</section>\n"
    end

    # What is already HTML is put away while the rest is read, a number between two private characters standing for it, so that no star or underscore of an address or of code is taken for emphasis
    def inline( text )
      @kept ||= []
      text = text.gsub( /[\uE000\uE001]/, "" )
      text = text.gsub( /(?<![`\\])(`+)(?!`)(.+?)(?<!`)\1(?!`)/m ) { keep( "<code>#{ escape( $2.tr( "\n", " " ).sub( /\A (.*[^ ].*) \z/, "\\1" ) ) }</code>" ) }
      text = text.gsub( /\\([!-\/:-@\[-`{-~])/ ) { keep( escape( $1 ) ) }
      text = text.gsub( /<(https?:\/\/[^\s<>]+)>/ ) { keep( link( $1, nil ) + escape( $1 ) + "</a>" ) }
      text = text.gsub( /<([\w.+-]+@[\w-]+(?:\.[\w-]+)+)>/ ) { keep( link( "mailto:#{ $1 }", nil ) + escape( $1 ) + "</a>" ) }
      text = text.gsub( TAG ) { |tag| keep( tag ) }
      text = text.gsub( /!\[(#{ WORDS_BRACKETED })\]#{ ADDRESS }/m ) { keep( picture( $1, $2 || $3, $4 || $5 || $6 ) ) }
      text = text.gsub( /!\[(#{ WORDS_BRACKETED })\](?:\[([^\[\]]*)\])?/m ) { |written| referred( $1, $2 )&.then { |address, title| keep( picture( $1, address, title ) ) } || written }
      text = text.gsub( /\[\^([^\]\s]+)\]/ ) { |written| footnote_call( $1 ) || written }
      text = text.gsub( /\[(#{ WORDS_BRACKETED })\]#{ ADDRESS }/m ) { keep( link( $2 || $3, $4 || $5 || $6 ) ) + $1 + keep( "</a>" ) }
      text = text.gsub( /\[(#{ WORDS_BRACKETED })\](?:\[([^\[\]]*)\])?/m ) { |written| referred( $1, $2 )&.then { |address, title| keep( link( address, title ) ) + $1 + keep( "</a>" ) } || written }
      text = text.gsub( /(?<![[:word:]\/"'=])(?:https?:\/\/|www\.)[^\s<>"\uE000\uE001]+/ ) { |address| bare_link( address ) }
      text = escape_text( text )
      put_back( emphasized( text ).gsub( / {2,}\n|\\\n/, "<br>\n" ) )
    end

    def emphasized( text )
      text = text.gsub( /(?<!\*)\*\*\*(?=[^\s*])(.+?)(?<=[^\s*])\*\*\*(?!\*)/m, "<em><strong>\\1</strong></em>" )
      text = text.gsub( /\*\*(?=\S)(.+?)(?<=\S)\*\*(?!\*)/m, "<strong>\\1</strong>" )
      text = text.gsub( /\*(?=[^\s*])(.+?)(?<=[^\s*])\*(?!\*)/m, "<em>\\1</em>" )
      text = text.gsub( /(?<![[:word:]])___(?=[^\s_])(.+?)(?<=[^\s_])___(?![[:word:]])/m, "<em><strong>\\1</strong></em>" )
      text = text.gsub( /(?<![[:word:]])__(?=\S)(.+?)(?<=\S)__(?![[:word:]])/m, "<strong>\\1</strong>" )
      text = text.gsub( /(?<![[:word:]])_(?=[^\s_])(.+?)(?<=[^\s_])_(?![[:word:]])/m, "<em>\\1</em>" )
      text.gsub( /(?<!~)(~{1,2})(?=[^\s~])(.+?)(?<=[^\s~])\1(?!~)/m, "<del>\\2</del>" )
    end

    def keep( html )
      @kept << html
      "\uE000#{ @kept.length - 1 }\uE001"
    end

    def put_back( text )
      text = text.gsub( /\uE000(\d+)\uE001/ ) { @kept[ $1.to_i ] } while text.include?( "\uE000" )
      text
    end

    # an attribute holds no HTML: what was put away in it comes back as the characters it was written with
    def plain( text )
      CGI.unescapeHTML( put_back( text.to_s ).gsub( TAG, "" ) )
    end

    def link( address, title )
      "<a href=\"#{ escape( plain( address ) ) }\"#{ " title=\"#{ escape( plain( title ) ) }\"" if title.present? }>"
    end

    def picture( words, address, title )
      "<img src=\"#{ escape( plain( address ) ) }\" alt=\"#{ escape( plain( words ) ) }\"#{ " title=\"#{ escape( plain( title ) ) }\"" if title.present? }>"
    end

    def referred( words, name )
      @references[ ( name.presence || words ).squish.downcase ]
    end

    # the full stop or the bracket after an address isn't part of it
    def bare_link( address )
      rest = address[ /[?!.,:;*_~'")\]]+\z/ ].to_s
      rest = rest.delete_prefix( ")" ) if rest.start_with?( ")" ) && address.count( "(" ) >= address.count( ")" )
      address = address.delete_suffix( rest )
      keep( link( address.start_with?( "www." ) ? "http://#{ address }" : address, nil ) + escape( address ) + "</a>" ) + rest
    end

    def footnote_call( name )
      return unless @footnotes.key?( name.downcase )
      @footnotes_called |= [ name.downcase ]
      number = @footnotes_called.index( name.downcase ) + 1
      keep( "<sup><a id=\"footnote-called-#{ number }\" href=\"#footnote-#{ number }\">#{ number }</a></sup>" )
    end

    def escape( text )
      ERB::Util.html_escape( text.to_s ).to_s
    end

    # the entities the text was written with are left as they are
    def escape_text( text )
      text.gsub( /&(?!(?:#\d+|#x\h+|[a-zA-Z][a-zA-Z0-9]*);)/, "&amp;" ).gsub( "<", "&lt;" ).gsub( ">", "&gt;" )
    end

    def addressed( html )
      return html.html_safe unless @address
      page = Nokogiri::HTML5.fragment( html )
      page.css( "img[src]" ).each { |picture| picture[ "src" ] = @address.call( picture[ "src" ], :picture ).to_s }
      page.css( "source[srcset]" ).each { |source| source[ "srcset" ] = @address.call( source[ "srcset" ], :picture ).to_s }
      page.css( "a[href]" ).each { |link| link[ "href" ] = @address.call( link[ "href" ], :link ).to_s unless link[ "href" ].start_with?( "#" ) }
      page.to_html.html_safe
    end
end

#	markdown.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
