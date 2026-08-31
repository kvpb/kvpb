require "open3"

# A repository of the code part: a bare clone in storage/repositories, read through git itself. Nothing of it is in the database; without the folder there are no repositories, and the part stays closed
class Repository
  class Missing < StandardError; end

  # git reads none of the server's own settings, and takes a path for a path, whatever it is made of
  ENVIRONMENT = { "GIT_CONFIG_GLOBAL" => File::NULL, "GIT_CONFIG_NOSYSTEM" => "1", "GIT_LITERAL_PATHSPECS" => "1", "GIT_OPTIONAL_LOCKS" => "0", "GIT_TERMINAL_PROMPT" => "0", "LC_ALL" => "C" }.freeze
  FORMAT_COMMIT = "%H%x02%P%x02%an%x02%aI%x02%cn%x02%cI%x02%s%x02%b".freeze
  EMPTY_TREE = "4b825dc642cb6eb9a060e54bf8d69288fbee4904".freeze
  LINK = "120000".freeze
  COMMITS_PER_PAGE = 30
  RESULTS = 100
  SIZE_SHOWN = 1.megabyte
  # of a commit, how many files are listed, and how many changed lines are shown, in one file and in all
  FILES_LISTED = 300
  LINES_OF_FILE = 1500
  LINES_OF_COMMIT = 6000
  # what isn't the author's own, as far as the share of each language goes
  NOT_COUNTED = %r{(?:\A|/)(?:node_modules|vendor|third_party|dist|public/assets|tmp|log|\.bundle)/}

  Commit = Struct.new( :sha, :parents, :author, :written_at, :committer, :committed_at, :subject, :body ) do
    def short
      sha.first( 7 )
    end

    def merge?
      parents.many?
    end
  end
  Entry = Struct.new( :mode, :kind, :sha, :size, :name, :path, :commit )
  Reference = Struct.new( :name, :kind, :sha, :committed_at )
  Change = Struct.new( :path, :path_former, :additions, :deletions, :binary, :patch, :deleted ) do
    # the commit another repository, kept in this one as a submodule, is at
    def submodule
      patch.scan( /^[+-]Subproject commit (\h+)$/ ).flatten.last if patch&.match?( /^(?:(?:new|deleted) file mode|index \h+\.\.\h+) 160000$/ )
    end
  end
  Share = Struct.new( :language, :part )
  FORM = Zlib.crc32( [ Commit, Entry, Reference, Change, Share ].map( &:members ).join( " " ) )

  cattr_accessor :root, default: Rails.root.join( "storage/repositories" )

  attr_reader :name

  class << self
    # a name may begin with a dot
    def names
      root.glob( "*.git", File::FNM_DOTMATCH ).map { |path| path.basename( ".git" ).to_s }
    end

    def none?
      names.none?
    end

    # the one worked on last first
    def all
      names.map { |name| new( name ) }.reject( &:empty? ).sort_by { |repository| [ -repository.updated_at.to_i, repository.name.downcase ] }
    end

    def exist?( name )
      name.to_s.match?( /\A[\w.-]+\z/ ) && root.join( "#{ name }.git" ).directory?
    end

    def find( name )
      raise Missing, "no repository #{ name }" unless exist?( name )

      new( name.to_s )
    end
  end

  def initialize( name )
    @name = name
  end

  def to_param
    name
  end

  def path
    root.join( "#{ name }.git" )
  end

  def empty?
    branches.empty?
  end

  # git's own place for it: the file named description
  def description
    @description ||= path.join( "description" ).then { |file| file.file? ? file.read.strip : "" }.then { |text| text.start_with?( "Unnamed repository" ) ? "" : text }
  end

  # whose repository this one is a fork of, and its name, as in "owner/name": the mirror writes it
  def fork_of
    @fork_of ||= path.join( "fork" ).then { |file| file.file? ? file.read[ %r{\A[\w.-]+/[\w.-]+\z} ].to_s : "" }
  end

  # the branches and the tags, kept until one of them moves
  def references
    @references ||= Rails.cache.fetch( [ "repository", FORM, name, "references", moved_at ], expires_in: 60.days ) do
      git( "for-each-ref", "--sort=-committerdate", "--sort=-creatordate", "--format=%(refname)%00%(objectname)%00%(*objectname)%00%(creatordate:iso-strict)", "refs/heads", "refs/tags" ).lines( chomp: true ).map do |line|
        full, sha, sha_tagged, date = line.split( "\0" )
        _, kind, name = full.split( "/", 3 )
        Reference.new( name, kind == "tags" ? :tag : :branch, sha_tagged.presence || sha, ( Time.iso8601( date ) if date.present? ) )
      end
    end
  end

  def branches
    references.select { |reference| reference.kind == :branch }
  end

  def tags
    references.select { |reference| reference.kind == :tag }
  end

  def branch_default
    @branch_default ||= begin
      name = git( "symbolic-ref", "--short", "HEAD" ).strip
      branches.find { |branch| branch.name == name } || branches.first
    end
  end

  def updated_at
    branches.filter_map( &:committed_at ).max
  end

  # The revision and the path an address has in it, one after the other: the longest name of a branch or a tag it begins with, or else a commit's number
  def locate( address )
    address = address.to_s
    reference = references.select { |candidate| address == candidate.name || address.start_with?( "#{ candidate.name }/" ) }.max_by { |candidate| candidate.name.length }
    name = reference&.name || address.split( "/" ).first.to_s
    [ name, reference&.sha || resolve( name ), clean( address.delete_prefix( name ) ) ]
  end

  # The whole number of a commit from the beginning of it. One that no branch and no tag leads to any more was taken out of the history: it isn't shown
  def resolve( number )
    raise Missing, "no commit #{ number }" unless number.to_s.match?( /\A\h{7,40}\z/ )

    sha = git( "rev-parse", "--verify", "--quiet", "--end-of-options", "#{ number }^{commit}" ).strip
    raise Missing, "no commit #{ number }" if git( "for-each-ref", "--count=1", "--contains=#{ sha }", "refs/heads", "refs/tags" ).blank?

    sha
  end

  # :tree, :blob, or :commit for what is another repository
  def kind( sha, path )
    return :tree if path.blank?

    entry( sha, path ).kind
  end

  def entry( sha, path )
    line = git( "ls-tree", "-z", "--long", sha, "--", path ).split( "\0" ).first
    raise Missing, "no file #{ path }" if line.nil?

    read_entry( line, File.dirname( path ) )
  end

  # A folder's folders, then its files, each with the last commit that changed it
  def tree( sha, path = "" )
    cache( sha, "tree", path ) do
      entries = git( "ls-tree", "-z", "--long", path.present? ? "#{ sha }:#{ path }" : sha ).split( "\0" ).map { |line| read_entry( line, path ) }
      commits = commits_last( sha, path, entries.map( &:name ) )
      entries.each { |entry| entry.commit = commits[ entry.name ] }
      entries.sort_by { |entry| [ entry.kind == :blob ? 1 : 0, entry.name.downcase, entry.name ] }
    end
  end

  # where each repository kept in this one as a submodule comes from, by its path
  def submodules( sha )
    cache( sha, "submodules" ) do
      text_of( read( sha, ".gitmodules" ) ).split( /^\s*\[/ ).filter_map { |part| [ part[ /^\s*path\s*=\s*(.+?)\s*$/, 1 ], part[ /^\s*url\s*=\s*(.+?)\s*$/, 1 ] ] }.select( &:all? ).to_h
    rescue Missing
      {}
    end
  end

  # the bytes of a file
  def read( sha, path )
    git( "cat-file", "blob", "#{ sha }:#{ path }" )
  end

  def commit( sha )
    read_commit( git( "log", "-1", "--format=#{ FORMAT_COMMIT }", sha, "--" ) )
  end

  def count_commits( sha )
    cache( sha, "count" ) { git( "rev-list", "--count", sha, "--" ).to_i }
  end

  # a page of the history, of all of it or of one path's, and whether there is another
  def commits( sha, path = "", page: 1 )
    found = git( "log", "-z", "--format=#{ FORMAT_COMMIT }", "--skip=#{ ( page - 1 ) * COMMITS_PER_PAGE }", "--max-count=#{ COMMITS_PER_PAGE + 1 }", sha, "--", *path.presence ).split( "\0" ).map { |text| read_commit( text ) }
    [ found.first( COMMITS_PER_PAGE ), found.size > COMMITS_PER_PAGE ]
  end

  def commit_last( sha, path )
    cache( sha, "last", path ) { commits( sha, path ).first.first }
  end

  # What a commit changed, against its first parent: every file, and the lines of those that aren't too long
  def changes( sha )
    cache( sha, "changes" ) do
      parent = commit( sha ).parents.first || EMPTY_TREE
      found = read_numbers( git( "diff-tree", "-r", "-M", "-z", "--numstat", parent, sha ) )
      deleted = text_of( git( "diff-tree", "-r", "-M", "-z", "--name-only", "--diff-filter=D", parent, sha ) ).split( "\0" ).to_set
      found.each { |change| change.deleted = deleted.include?( change.path ) }
      lines = 0
      shown = found.first( FILES_LISTED ).select { |change| !change.binary && change.additions + change.deletions <= LINES_OF_FILE && ( lines += change.additions + change.deletions ) <= LINES_OF_COMMIT }
      if shown.any?
        paths = shown.flat_map { |change| [ change.path_former, change.path ] }.compact.uniq
        patches = text_of( git( "diff-tree", "-r", "-M", "-p", "--no-color", "--no-ext-diff", "--no-textconv", parent, sha, "--", *paths ) ).split( /^(?=diff --git )/ )
        shown.zip( patches ) { |change, patch| change.patch = patch if patches.size == shown.size }
      end
      found
    end
  end

  # who wrote each run of lines of a file: the commit, and how many lines it is of
  def blame( sha, path )
    cache( sha, "blame", path ) do
      commits, runs, current = {}, [], nil
      text_of( git( "blame", "--porcelain", sha, "--", path ) ).each_line( chomp: true ) do |line|
        if line.start_with?( "\t" )
          runs.last && runs.last.first == current ? runs.last[ 1 ] += 1 : runs << [ current, 1 ]
        elsif ( number = line[ /\A(\h{40}) \d+ \d+/, 1 ] )
          current = number
          commits[ current ] ||= Commit.new( sha: current, parents: [] )
        else
          key, value = line.split( " ", 2 )
          case key
          when "author" then commits[ current ].author = value
          when "author-time" then commits[ current ].written_at = Time.zone.at( value.to_i )
          when "summary" then commits[ current ].subject = value
          end
        end
      end
      runs.map { |number, count| [ commits[ number ], count ] }
    end
  end

  # by how much they wrote
  def contributors( sha )
    cache( sha, "contributors" ) { git( "shortlog", "-s", "-n", sha, "--" ).lines( chomp: true ).map { |line| line.strip.split( "\t", 2 ).then { |count, name| [ name, count.to_i ] } } }
  end

  # how many commits each of the last fifty-two weeks has, the oldest first
  def weeks( sha, now: Time.current )
    cache( sha, "weeks", now.to_date.cweek ) do
      counts = Array.new( 52, 0 )
      git( "log", "--format=%ct", "--since=#{ ( now - 52.weeks ).to_i }", sha, "--" ).each_line { |line| ( ( now.to_i - line.to_i ) / 1.week.to_i ).then { |age| counts[ 51 - age ] += 1 if age.between?( 0, 51 ) } }
      counts
    end
  end

  # the share of each language, the largest first, by the size of the files
  def languages( sha )
    cache( sha, "languages" ) do
      sizes = Hash.new( 0 )
      lines_first = read_lines_first( sha )
      git( "ls-tree", "-r", "-z", "--long", sha ).split( "\0" ).each do |line|
        entry = read_entry( line, "" )
        next if !lines_first.key?( entry.path ) || entry.mode == LINK || entry.path.match?( NOT_COUNTED )

        language = Language.of( entry.name, lines_first[ entry.path ] )
        sizes[ language.id == :erb ? :html : language.id ] += entry.size if language&.counted
      end
      total = sizes.values.sum
      total.zero? ? [] : sizes.sort_by { |_, size| -size }.map { |id, size| Share.new( id, size.fdiv( total ) ) }
    end
  end

  # the text a folder is presented by, and the license: the names of their files
  def readme( entries )
    entries.select { |entry| entry.kind == :blob && entry.name.match?( /\Areadme(?:\.(?:md|markdown|txt))?\z/i ) }.min_by { |entry| [ ".md", ".markdown", ".txt", "" ].index( File.extname( entry.name ).downcase ) }
  end

  def license( sha )
    cache( sha, "license" ) do
      entry = tree( sha ).find { |candidate| candidate.kind == :blob && candidate.name.match?( /\A(?:licen[cs]e|copying|unlicense)(?:\.(?:md|txt))?\z/i ) }
      entry && [ entry.name, License.name_of( text_of( read( sha, entry.path ) ) ) ]
    end
  end

  # where some words are in the files: the file, the number of the line and the line
  def search( sha, words )
    return [] if words.to_s.strip.length < 2

    git( "grep", "-z", "-n", "-I", "-i", "-F", "--max-count=10", "-e", words.strip, sha, "--", statuses: [ 0, 1 ] ).then { |found| text_of( found ) }.lines( chomp: true ).first( RESULTS ).filter_map do |line|
      place, number, text = line.split( "\0", 3 )
      [ place.delete_prefix( "#{ sha }:" ), number.to_i, text.to_s.strip.truncate( 240 ) ] if number
    end
  end

  # all of it in one file, as it was at a commit
  def archive( sha, format, prefix )
    git( "archive", "--format=#{ format }", "--prefix=#{ prefix }/", sha )
  end

  # as text: UTF-8, or whatever else it was written in
  def text_of( bytes )
    text = bytes.dup.force_encoding( Encoding::UTF_8 )
    return text.delete_prefix( "\uFEFF" ) if text.valid_encoding?
    return bytes.dup.force_encoding( Encoding::UTF_16 ).encode( Encoding::UTF_8, invalid: :replace, undef: :replace ) if bytes.byteslice( 0, 2 ).in?( [ "\xFF\xFE".b, "\xFE\xFF".b ] )

    bytes.dup.force_encoding( Encoding::Windows_1252 ).encode( Encoding::UTF_8, invalid: :replace, undef: :replace )
  end

  private
    # git is given its words one by one: there is no command line to be read by a shell
    # the first line of each file that is a text: it may say which program the file is for
    def read_lines_first( sha )
      text_of( git( "grep", "-z", "-n", "-I", "--max-count=1", "-e", "", sha, "--", statuses: [ 0, 1 ] ) ).lines( chomp: true ).filter_map do |line|
        place, number, text = line.split( "\0", 3 )
        [ place.delete_prefix( "#{ sha }:" ), text ] if number
      end.to_h
    end

    # git writes a branch or a tag as a file of its folder, or all of them in one file
    def moved_at
      [ path.join( "HEAD" ), path.join( "packed-refs" ), *path.glob( "refs/**/" ) ].filter_map { |place| place.mtime.to_f if place.exist? }.max
    end

    def git( *words, statuses: [ 0 ] )
      out, error, status = Open3.capture3( ENVIRONMENT, "git", "--git-dir=#{ path }", "-c", "core.quotePath=false", *words, binmode: true )
      raise Missing, "#{ name }: #{ error.to_s.lines.first.to_s.strip }" unless statuses.include?( status.exitstatus )

      out
    end

    # what is worked out from a commit is the same for good, as long as it is kept in the same form
    def cache( sha, *what, & )
      Rails.cache.fetch( [ "repository", FORM, name, sha, *what ], expires_in: 60.days, & )
    end

    def clean( path )
      parts = path.to_s.split( "/" ).reject( &:empty? )
      raise Missing, "no file #{ path }" if parts.any? { |part| part == "." || part == ".." || part.include?( "\0" ) }

      parts.join( "/" )
    end

    def read_entry( line, folder )
      fields, file = line.split( "\t", 2 )
      mode, kind, sha, size = fields.split
      file = text_of( file )
      name = File.basename( file )
      path = file.include?( "/" ) || folder.blank? || folder == "." ? file : "#{ folder }/#{ file }"
      Entry.new( mode, kind.to_sym, sha, size.to_i, name, path )
    end

    def read_commit( text )
      sha, parents, author, written, committer, committed, subject, body = text_of( text ).split( "\x02", 8 )
      raise Missing, "no commit" if sha.blank?

      Commit.new( sha.strip, parents.split, author, Time.iso8601( written ), committer, Time.iso8601( committed ), subject, body.to_s.strip )
    end

    # the names a folder has, each with its last commit, from one reading of the history, the newest first, which stops when it has them all
    def commits_last( sha, path, names )
      found, wanted = {}, names.to_set
      prefix = path.present? ? "#{ path }/" : ""
      IO.popen( [ ENVIRONMENT, "git", "--git-dir=#{ self.path }", "-c", "core.quotePath=false", "log", "-z", "--no-renames", "--name-only", "--format=%x01#{ FORMAT_COMMIT }%x03", sha, "--", *path.presence, err: File::NULL ], "rb" ) do |out|
        out.each_line( "\x01" ) do |chunk|
          text, files = chunk.delete_suffix( "\x01" ).split( "\x03", 2 )
          next if files.blank?

          commit = nil
          files.split( "\0" ).each do |file|
            name = text_of( file.delete_prefix( "\n" ) ).delete_prefix( prefix ).split( "/" ).first
            next if name.nil? || found.key?( name ) || !wanted.include?( name )

            found[ name ] = commit ||= read_commit( text )
          end
          break if found.size == wanted.size
        end
      end
      # a file only a merge changed isn't in that reading
      ( names - found.keys ).each { |name| found[ name ] = commits( sha, "#{ prefix }#{ name }" ).first.first }
      found
    end

    def read_numbers( out )
      fields, changes = out.split( "\0" ), []
      while ( field = fields.shift )
        next if field.blank?

        additions, deletions, path = field.split( "\t", 3 )
        path_former, path = fields.shift( 2 ) if path.blank?
        changes << Change.new( text_of( path ), ( text_of( path_former ) if path_former ), additions.to_i, deletions.to_i, additions == "-", nil )
      end
      changes
    end
end

#	repository.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
