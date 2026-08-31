module JournalHelper
  # The New York Times's own formats of its paper, by the number of its columns: six when it began, in 1851, seven from December 1861, eight for most of the century after, six again since September 1976, and five on the fronts of its inner sections today.
  # Until 1976 a headline was as wide as its column, and the text ran down one column and on into the next; since then, every story is a rectangle of its own, as many columns wide as it is worth
  JOURNAL_FORMATS = {
    "six" => { columns: 6, set: "flow" },
    "seven" => { columns: 7, set: "flow" },
    "eight" => { columns: 8, set: "flow" },
    "modern" => { columns: 6, set: "modules" },
    "today" => { columns: 5, set: "modules" }
  }.freeze
  # no more columns than this, however wide the window, when they are let grow in number with it
  JOURNAL_COLUMNS_LIMIT = 12
  # no more stories side by side than this
  JOURNAL_ROW_LIMIT = 4
  # no fewer lines of a story than this under its title
  JOURNAL_LINES_LEAST = 12
  # How many words of a story the paper prints before it is continued on its own page: the first story has more room than the others. A rectangle is given more than it holds, and the stylesheet cuts what is too much
  JOURNAL_WORDS = { "flow" => [ 260, 120 ], "modules" => [ 1000, 1000 ] }.freeze
  # pieces that give an opinion are set ragged right, as newspapers set them apart from the news, which is justified
  JOURNAL_KINDS_RAGGED = %w[ opinion analysis review ].freeze

  def journal_format
    @journal_format ||= choice( :journal_format ).then { |format| format == "random" ? JOURNAL_FORMATS.keys.sample : format }
  end

  # How many columns each story takes in a paper of so many, every row of it full: from the last story back to the first, the rows that leave the least blank
  def story_widths( stories, columns )
    heights = stories.map { |_article, edition| ( 1..columns ).map { |width| story_heights( edition, width ) } }
    rows = { stories.length => [ 0, [] ] }
    ( stories.length - 1 ).downto( 0 ) do |first|
      counts = 1..[ JOURNAL_ROW_LIMIT, columns, stories.length - first ].min
      rows[ first ] = counts.filter_map do |count|
        blank, widths = row_widths( heights[ first, count ], columns, lead: first.zero? )
        [ blank + rows[ first + count ].first, widths + rows[ first + count ].last ] if widths
      end.min_by( &:first )
    end
    rows[ 0 ].last
  end

  # The best way to share the columns of a row among its stories, and the blank it leaves, in lines of a column. No story is wider than the lead of the day; a story alone on its row, or as wide as four columns or more, counts as if it left some blank too
  def row_widths( heights, columns, lead: false )
    shares( columns, heights.length ).filter_map do |widths|
      next if lead && widths.first < widths.max
      of_stories = heights.zip( widths ).map { |of_story, width| of_story[ width - 1 ] }
      height = of_stories.map( &:first ).max
      blank = widths.zip( of_stories ).sum { |width, ( _least, most )| width * [ height - most, 0 ].max }
      blank += 8 * widths.sum { |width| [ width - 3, 0 ].max * width }
      blank += 20 * columns if heights.length == 1 && 2 < columns
      [ blank, widths ]
    end.min_by( &:first )
  end

  # every way to share so many columns among so many stories
  def shares( columns, number )
    return [ [ columns ] ] if number == 1
    ( 1..( columns - number + 1 ) ).flat_map { |width| shares( columns - width, number - 1 ).map { |others| [ width, *others ] } }
  end

  # How high a story of so many columns is, in lines of its text: at least, once its text is cut, and at most, with the whole of it. An estimate, by the average width of the letters of Arial: the stylesheet does the rest
  def story_heights( edition, width )
    room = 180.0 * width
    size = 10 + 5 * width
    head = ( edition.headline.to_s.length * 0.56 * size / room ).ceil * size * 1.1 / 12.5 + 1
    head += ( edition.subheadline.length * 0.5 * ( 9.5 + width ) / room ).ceil * ( 9.5 + width ) * 1.2 / 12.5 + 0.5 if edition.subheadline.present?
    head += 1 if edition.kind != "article"
    if ( picture = edition.thumbnail )
      ratio = picture[ "width" ].to_f.positive? ? picture[ "height" ].to_f / picture[ "width" ].to_f : 2 / 3.0
      head += [ room * ratio / 12.5, 24 ].min + 0.5
    end
    text = edition.words / 5.8 / width
    @whole = choice( :journal_text ) == "whole" if @whole.nil?
    [ head + ( @whole ? text : [ text, JOURNAL_LINES_LEAST ].min ), head + text ]
  end

  # the widths for every number of columns there may be, for the stylesheet to pick by the width of the page
  def story_styles( stories )
    format = JOURNAL_FORMATS.fetch( journal_format )
    return [] unless format[ :set ] == "modules"
    widths = ( 2..( choice( :journal_width ) == "more" ? JOURNAL_COLUMNS_LIMIT : format[ :columns ] ) ).to_h { |columns| [ columns, story_widths( stories, columns ) ] }
    stories.each_index.map { |i| widths.map { |columns, of_stories| "--c#{ columns }: #{ of_stories[ i ] }" }.join( "; " ) }
  end

  def article_title( words )
    return words if words.present?
    # a title that isn't there is told in the grey half way between the text and the page (Karl, 2026-12-23)
    tag.span( manually_translate( "no title" ), class: "untitled", lang: language_of( "no title" ) )
  end

  # The text was cleaned when its file was read, and is again when it is printed: whatever a file holds, nothing but text and pictures ever reaches the page
  def article_html( part )
    sanitize( part.to_html, tags: Markdown::TAGS, attributes: Markdown::ATTRIBUTES )
  end

  # what a Word file sets by itself, in the head of its own article's page alone; nothing in it can close the element it is in
  def article_patch( edition )
    tag.style( edition.patch.gsub( "</", "<\\/" ).html_safe, id: "patch", data: { turbo_track: "dynamic" } )
  end

  def found_in( edition, piece )
    { "file" => "in the file", "name" => "in its name", "dates" => "the file’s last change", "reception" => "when it came in", "nowhere" => "by default" }[ edition.found[ piece.to_s ] ]
  end

  # the paragraphs a story begins with, without what a reader could only use on its own page: the calls of its notes and its links
  def story_beginning( edition, words )
    safe_join( edition.beginning( words ).map do |paragraph|
      copy = paragraph.dup
      copy.css( "sup:has( a ), img, .tab" ).remove
      copy.css( "a" ).each { |link| link.replace( link.children ) }
      paragraph[ "class" ] == "raw" ? tag.p( copy.text.split( /\s+/ ).first( words ).join( " " ) ) : tag.p( article_html( copy.children ) )
    end )
  end

  # the whole of a story, but for the picture that is already at its head
  def story_whole( edition )
    copy = edition.text.dup
    if ( picture = copy.at_css( "img" ) )
      ( picture.ancestors( "figure" ).first || picture ).remove
    end
    article_html( copy )
  end

  # the day it is where the journal is written: where its last file came from
  def journal_today
    Time.current.in_time_zone( Edition.order( received_at: :desc ).pick( :zone ) || Time.zone ).to_date
  end

  def journal_years
    @journal_years ||= Article.published.unscope( :order ).distinct.pluck( Arel.sql( "strftime( '%Y', published_on )" ) ).compact.sort.reverse
  end
end

#	journal_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
