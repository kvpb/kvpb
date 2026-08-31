# A file handed over for the journal: the text of an article, and what is told of it, looked for in the file first, then in its name, then among the file's own dates
class Manuscript
  EXTENSIONS = %w[ .docx .md .markdown .txt ].freeze
  EXTENSIONS_PICTURE = %w[ .jpg .jpeg .png .gif .webp .avif ].freeze

  # the names a piece of information may be given under, on the first page of a Word file or at the head of a text, one a line, "title: …"
  KEYS = {
    headline: %w[ title titre titel ],
    subheadline: %w[ subtitle sous-titre untertitel ],
    author: %w[ author auteur autor ],
    date: %w[ date datum ],
    language: %w[ language langue sprache ],
    kind: %w[ kind genre art ],
    identifier: %w[ article artikel ],
    correction: %w[ correction berichtigung ]
  }.freeze

  LANGUAGES = {
    "en" => %w[ en english anglais englisch 英語 ],
    "fr" => %w[ fr french français francais französisch フランス語 ],
    "de" => %w[ de german allemand deutsch ドイツ語 ],
    "ja" => %w[ ja jp japanese japonais japanisch 日本語 ]
  }.freeze

  # what kind of piece an article is, the first being the plain one, that isn't told on the page
  KINDS = {
    "article" => %w[ article artikel news 記事 ],
    "opinion" => %w[ opinion op-ed column tribune meinung kolumne 意見 ],
    "analysis" => %w[ analysis analyse 分析 ],
    "review" => %w[ review critique kritik 批評 ],
    "research" => %w[ research recherche forschung 研究 ],
    "investigation" => %w[ investigation enquête untersuchung 調査 ],
    "log" => %w[ log logbook journal-de-bord logbuch 日誌 ]
  }.freeze

  # what the straight quotation marks of a text are printed as, where it isn't as in English
  QUOTES = {
    "fr" => { double_left_quote: "«\u00A0", double_right_quote: "\u00A0»" },
    "de" => { double_left_quote: "„", double_right_quote: "“" }
  }.freeze

  attr_reader :name, :headline, :subheadline, :author, :correction, :language, :kind, :identifier, :dated_at, :received_at, :found, :body, :patch

  # written_at: the last change of the file on the machine it comes from; raw: a .txt is printed as it was typed instead of being read as Markdown; address: what gives a picture its address, from its name
  def initialize( name, bytes, written_at: nil, received_at: Time.current, raw: false, address: nil )
    @name = name.unicode_normalize( :nfc )
    @bytes = bytes
    @written_at = written_at
    @received_at = received_at
    @raw = raw
    @address = address
    @found = {}
    @told = {}
    @patch = ""
    read_name
    word? ? read_word : read_text
    conclude
  end

  def word?
    extension == ".docx"
  end

  def extension
    File.extname( name ).downcase
  end

  # an address, a picture's or a link's, that is only a name is a file's of the same folder
  def self.address_of( written, folder )
    written.match?( %r{\A(?:[a-z][a-z0-9+.\-]*:|/|#)}i ) ? written : folder.call( CGI.unescape( written.delete_prefix( "./" ) ) )
  end

  private
    #   t h e   n a m e

    # "2026-12-25 a day in Zion.en.opinion.md": a date at one end, the language and the kind at the other, and whatever isn't one of these belongs to the title
    def read_name
      words = File.basename( name, ".*" ).sub( /~[\dTZ.]+\z/, "" )
      @from_name = {}
      4.times do
        match = words.match( /(?<=\S)(?:[._]|[ ]?[(\[])([^\s._()\[\]]+)[)\]]?\z/ )
        break unless match
        language, kind = language_named( match[ 1 ], short: true ), named( KINDS, match[ 1 ] )
        if language && !@from_name[ :language ] then @from_name[ :language ] = language
        elsif kind && !@from_name[ :kind ] then @from_name[ :kind ] = kind
        else break
        end
        words = match.pre_match
      end
      @from_name[ :date ], words = WrittenDate.take_off( words )
      words = words.tr( "_", " " ).squish
      @from_name[ :headline ] = words.presence
      @from_name[ :identifier ] = words.parameterize.presence
    end

    def named( names, word )
      word = word.to_s.strip.downcase
      names.find { |_, words| words.include?( word ) }&.first
    end

    # any language may be told, by its tag, "it" or "pt-BR"; in a file's name, only one of the site's, since a word may be two letters long
    def language_named( word, short: false )
      word = word.to_s.strip.downcase.tr( "_", "-" )
      named( LANGUAGES, word ) || named( LANGUAGES, word.split( "-" ).first ) || ( word[ /\A[a-z]{2,3}(?=-|\z)/ ] unless short )
    end

    #   t h e   i n f o r m a t i o n

    # a line that tells which piece of information it gives
    def tell( line )
      key, value = line.split( /\s*[:\t]\s*/, 2 )
      key = named( KEYS, key )
      return false unless key && value.present?
      value = value.strip.sub( /\A(["'“«])\s*(.*?)\s*(["'”»])\z/, "\\2" )
      case key
      when :date then value = WrittenDate.read( value )
      when :language then value = language_named( value )
      when :kind then value = named( KINDS, value )
      when :identifier then value = value.parameterize.presence
      end
      @told[ key ] = value if value
      true
    end

    # a line of a Word file's first page that doesn't: a date, a language or a kind is known for what it is, the title is the first of the others, and the subtitle the second
    def guess( line )
      if @told[ :date ].nil? && ( date = WrittenDate.read( line, alone: true ) ) then @told[ :date ] = date
      elsif @told[ :language ].nil? && named( LANGUAGES, line ) then @told[ :language ] = named( LANGUAGES, line )
      elsif @told[ :kind ].nil? && named( KINDS, line ) then @told[ :kind ] = named( KINDS, line )
      elsif @told[ :headline ].nil? then @told[ :headline ] = line
      elsif @told[ :subheadline ].nil? then @told[ :subheadline ] = line
      end
    end

    #   t h e   f i l e

    def read_word
      word = WordDocument.new( @bytes, address: ->( picture ) { @address ? @address.call( picture ) : picture } )
      ( word.information || [] ).reject { |line| tell( line ) }.each { |line| guess( line ) }
      @body = word.to_html
      @patch = word.patch
      # the file's own properties hold the date it was last saved, whatever machine it was copied on since
      @written_at = WrittenDate.read( word.properties[ :modified_at ].to_s ) || @written_at
    end

    def read_text
      text = @bytes.dup.force_encoding( "UTF-8" )
      text = @bytes.dup.force_encoding( "Windows-1252" ).encode( "UTF-8", invalid: :replace, undef: :replace ) unless text.valid_encoding?
      lines = text.delete_prefix( "\uFEFF" ).gsub( /\r\n?/, "\n" ).split( "\n", -1 )
      if lines.first&.match?( /\A---\s*\z/ ) && ( ending = lines.drop( 1 ).index { |line| line.match?( /\A(?:---|\.\.\.)\s*\z/ ) } )
        lines[ 1, ending ].each { |line| tell( line ) }
        lines = lines.drop( ending + 2 )
      else
        told = lines.take_while { |line| tell( line ) }.length
        lines = lines.drop( told )
        lines.shift if 0 < told && lines.first&.match?( /\A(?:---)?\s*\z/ )
      end
      text = lines.join( "\n" )
      language = @told[ :language ] || @from_name[ :language ] || "en"
      if extension == ".txt" && @raw
        @body = "<div class=\"raw\">#{ ERB::Util.html_escape( text.strip ) }</div>".html_safe
      else
        @body = Markdown.new( text, language: language, address: ->( written, _ ) { @address ? self.class.address_of( written, @address ) : written } ).to_html
      end
    end

    #   t h e   a r t i c l e

    def conclude
      @language = find( :language, @told[ :language ], @from_name[ :language ], "en" )
      set_body
      @headline = set_signs( find( :headline, @told[ :headline ], @from_name[ :headline ], nil ) )
      @subheadline = set_signs( @told[ :subheadline ] )
      @author = @told[ :author ]
      @correction = set_signs( @told[ :correction ] )
      @kind = find( :kind, @told[ :kind ], @from_name[ :kind ], "article" )
      @identifier = @told[ :identifier ] || @from_name[ :identifier ] || @headline&.parameterize.presence
      @dated_at = find( :date, @told[ :date ], @from_name[ :date ], nil ) || date_of_file
    end

    def set_signs( words )
      RubyPants.new( words, [ :quotes, :oldschool, :character_entities ], QUOTES.fetch( language, {} ) ).to_html if words
    end

    # where a piece of information was found is kept with it, for the back end to say so
    def find( piece, in_file, in_name, otherwise )
      @found[ piece ] = in_file ? "file" : in_name ? "name" : "nowhere"
      in_file || in_name || otherwise
    end

    # an article always has a date, or the order of the journal breaks: without any other, that of its reception, to the nanosecond
    def date_of_file
      @found[ :date ] = @written_at ? "dates" : "reception"
      @written_at || received_at
    end

    # The title is the page's, so it is taken out of the text, the subtitle right under it too, and every other title is a section's
    def set_body
      page = Nokogiri::HTML5.fragment( @body )
      first = page.element_children.first
      if first&.name == "h1"
        @told[ :headline ] ||= first.text.squish
        second = first.next_element
        if second && ( second.name == "h2" && !word? || second[ "class" ].to_s.split.include?( "subtitle" ) )
          @told[ :subheadline ] ||= second.text.squish
          second.remove
        end
        first.remove
      end
      page.css( "h1" ).each { |title| title.name = "h2" }
      page.css( "p > img:only-child" ).each { |picture| set_picture( picture ) }
      hold_signs( page ) if language == "fr"
      @body = page.to_html.strip.html_safe
    end

    # a picture alone in its paragraph is a figure, and its title the caption under it
    def set_picture( picture )
      paragraph = picture.parent
      return unless paragraph.children.all? { |child| child == picture || child.text? && child.text.strip.empty? }
      paragraph.name = "figure"
      paragraph.children.each { |child| child.remove unless child == picture }
      caption = picture.delete( "title" )&.value.presence
      paragraph.add_child( "<figcaption>#{ ERB::Util.html_escape( caption ) }</figcaption>" ) if caption
    end

    # French parts a colon, a semicolon, an exclamation mark or a question mark from its word by a space, on which no line may be broken
    def hold_signs( page )
      page.xpath( ".//text()[not( ancestor::pre or ancestor::code )]" ).each do |text|
        held = text.content.gsub( / (?=[?!;])/, "\u202F" ).gsub( / (?=:(?:\s|\z))/, "\u00A0" ).gsub( "« ", "«\u00A0" ).gsub( " »", "\u00A0»" )
        text.content = held if held != text.content
      end
    end
end

#	manuscript.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
