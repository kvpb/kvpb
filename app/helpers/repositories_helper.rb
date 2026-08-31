module RepositoriesHelper
  # Karl's own on GitHub, which these are copies of
  REPOSITORIES_ADDRESS = "https://github.com/kvpb".freeze

  # Whether a piece of the code part is shown: each can be taken out of it from the back end, one by one (Karl, 2026-12-23: "je pense que je vais épurer")
  def piece?( name )
    @pieces_hidden ||= Setting.current.code_pieces_hidden
    !@pieces_hidden.include?( name.to_s )
  end

  # one of the pages of a repository, at a revision and a path
  def code_page_path( page, revision = @revision, path = @path, **options )
    public_send( "repository_#{ page }_path", @repository, address: [ revision, path ].compact_blank.join( "/" ), **options )
  end

  # the same page at another branch or tag, where what it is about may not be
  def code_page_path_at( page, reference )
    @repository.kind( reference.sha, @path )
    code_page_path( page, reference.name )
  rescue Repository::Missing
    code_page_path( page == :commits ? :commits : :tree, reference.name, "" )
  end

  # the folders a path goes through, each with its own path
  def path_steps( path )
    path.split( "/" ).each_with_object( [] ) { |name, steps| steps << [ name, [ steps.last&.last, name ].compact.join( "/" ) ] }
  end

  # a moment: how long ago it is, as on GitHub, or its day
  def code_time( time )
    return if time.nil?

    words = choice( :code_dates ) == "date" || time.future? ? manually_translate_date( time.to_date ) : age_words( time )
    time_tag time, words, title: time.strftime( "%Y-%m-%d %H:%M %z" ), lang: translation_language
  end

  # the largest whole unit since a moment
  def age_words( time, now: Time.current )
    seconds = [ now - time, 0 ].max
    unit, length = AGES.find { |_, least| least <= seconds } || AGES.last
    count = [ ( seconds / length ).floor, 1 ].max
    manually_translate( count == 1 ? "%{count} #{ unit } ago" : "%{count} #{ unit }s ago" ) % { count: count }
  end
  AGES = { "year" => 365.25 * 86_400, "month" => 30.4375 * 86_400, "week" => 7 * 86_400, "day" => 86_400, "hour" => 3600, "minute" => 60, "second" => 1 }.to_a.freeze

  # a number of things, in the words of the guest's language
  def count_of( number, noun )
    tag.span( manually_translate( number == 1 ? "%{count} #{ noun }" : "%{count} #{ noun.pluralize }" ) % { count: number_written( number ) }, lang: language_of( number == 1 ? "%{count} #{ noun }" : "%{count} #{ noun.pluralize }" ) )
  end

  # digits by threes, as each language sets them apart: a narrow space in French, a full stop in German, a comma in English and in Japanese
  def number_written( number )
    number.to_s.reverse.scan( /\d{1,3}/ ).join( { "fr" => "\u202F", "de" => "." }.fetch( Current.language, "," ) ).reverse
  end

  # the size of a file; French counts in octets
  def size_written( bytes )
    unit = Current.language == "fr" ? "o" : "B"
    return "#{ bytes }\u00A0#{ Current.language == "fr" ? "octet" : "byte" }#{ "s" unless bytes == 1 || ( bytes.zero? && Current.language == "fr" ) }" if bytes < 1024 && !Current.language.in?( %w[ de ja ] )

    power = bytes.zero? ? 0 : [ Math.log( bytes, 1024 ).floor, 3 ].min
    size = bytes.fdiv( 1024**power )
    digits = size < 10 && power.positive? ? format( "%.1f", size ) : size.round.to_s
    digits = digits.tr( ".", "," ) if Current.language.in?( %w[ fr de ] )
    "#{ digits }\u00A0#{ [ "", Current.language == "fr" ? "k" : "K", "M", "G" ][ power ] }#{ unit }"
  end

  # a year of commits, a bar for each week
  def activity_graph( weeks )
    most = [ weeks.max, 1 ].max
    bars = weeks.each_with_index.filter_map { |count, week| tag.rect( x: week * 3, y: ( 20 - 20.0 * count / most ).round( 2 ), width: 2, height: ( 20.0 * count / most ).round( 2 ) ) if count.positive? }
    tag.svg( safe_join( [ tag.title( strip_tags( count_of( weeks.sum, "commit" ) ) ), *bars ] ), viewBox: "0 0 155 20", preserveAspectRatio: "none", class: "activity", role: "img" )
  end

  # A text of a repository, formatted: its links lead to the pages of the files they name, its pictures are the files themselves, its blocks of code are colored
  def formatted_text( file )
    folder = File.dirname( file.path ).then { |name| name == "." ? "" : name }
    address = lambda do |written, kind|
      next written if written.blank? || written.match?( %r{\A(?:[a-z][a-z\d+.-]*:|//|#)}i )

      path, rest = written.split( /(?=[?#])/, 2 )
      steps = path.start_with?( "/" ) ? [] : folder.split( "/" )
      CGI.unescape( path.gsub( "+", "%2B" ) ).split( "/" ).each { |step| step == ".." ? steps.pop : ( steps << step unless step.in?( [ "", "." ] ) ) }
      code_page_path( kind == :picture ? :raw : ( path.end_with?( "/" ) || steps.empty? ? :tree : :blob ), @revision, steps.join( "/" ) ) + rest.to_s
    end
    code = ->( text, language ) { Syntax.lines( text, Language.of( ".#{ language.to_s.downcase }" )&.syntax || Language.of( language.to_s.downcase )&.syntax || Language.find( language.to_s.downcase )&.syntax ).join( "\n" ) }
    Markdown.new( file.text, address: address, code: code, rank: 1 ).to_html
  end

  # The lines of a patch: what each is, its number before and after, and its text, colored from one end of a hunk to the other on each side
  def patch_lines( change )
    syntax = Language.of( change.path )&.syntax
    change.patch.split( /^(?=@@ )/ ).drop( 1 ).flat_map do |hunk|
      heading, *lines = hunk.lines( chomp: true )
      before, after = heading.match( /@@ -(\d+)(?:,\d+)? \+(\d+)/ ).captures.map( &:to_i )
      lines = lines.reject { |line| line.start_with?( "\\" ) }
      sides = { "-" => lines.reject { |line| line.start_with?( "+" ) }, "+" => lines.reject { |line| line.start_with?( "-" ) } }.transform_values { |side| Syntax.lines( side.map { |line| line[ 1.. ] }.join( "\n" ), syntax ) }
      [ [ :hunk, nil, nil, heading ] ] + lines.map do |line|
        case line[ 0 ]
        when "-" then [ :removed, before, nil, sides[ "-" ].shift ].tap { before += 1 }
        when "+" then [ :added, nil, after, sides[ "+" ].shift ].tap { after += 1 }
        else [ :kept, before, after, sides[ "+" ].shift.tap { sides[ "-" ].shift } ].tap { before += 1; after += 1 }
        end
      end
    end
  end

  # where a submodule leads: to the repository itself, here when it is one of these, at the commit that is kept
  def submodule_address( path, sha, revision )
    address = @repository.submodules( revision )[ path ].to_s.sub( /\Agit@([^:]+):/, "https://\\1/" ).delete_suffix( ".git" )
    return unless address.match?( %r{\Ahttps?://[\w.-]+/[\w./~-]+\z} )

    name = address.delete_prefix( "#{ REPOSITORIES_ADDRESS }/" )
    Repository.exist?( name ) ? repository_tree_path( name, address: sha ) : address
  end

  # the words looked for, marked in a line where they are found
  def marked( text, words )
    safe_join( text.split( /(#{ Regexp.escape( words ) })/i ).each_with_index.map { |part, index| index.odd? ? tag.mark( part ) : part } )
  end

  # "fork of", then whose repository it is a fork of
  def fork_line( repository )
    before, after = manually_translate( "fork of %{name}" ).split( "%{name}", 2 )
    tag.p( safe_join( [ before, link_to( repository.fork_of, "https://github.com/#{ repository.fork_of }", lang: "en" ), after ] ), class: "repository_fork", lang: language_of( "fork of %{name}" ) || "en" )
  end

  # the title of a commit, which leads to it
  def commit_link( commit, **options )
    link_to commit.subject.presence || commit.short, repository_commit_path( @repository, commit.sha ), title: commit.subject, **options
  end
end

#	repositories_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
