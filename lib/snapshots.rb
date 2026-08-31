require "date"
require "digest"
require "fileutils"
require "find"
require "open3"
require "shellwords"

# The site as it was at the end of each day, each day whole in a folder of its own, "2026-12-24", kept apart from the site. What has the same bytes as the day before is one and the same file, linked: a photograph is written once, however many days have it.
# "2026-12-24.sha256", beside it, lists what is in it, as `shasum -a 256 -c` reads it. Nothing of Rails is needed, so that a site that no longer starts can be saved and brought back
class Snapshots
  class Error < StandardError; end

  DAY = /\A\d{4}-\d{2}-\d{2}\z/
  SUM = /\A(\h{64})  (.+)\z/
  DATABASE = /\.sqlite3\z/
  LEFT_OUT = /(_(cache|queue|cable)\.sqlite3|\.sqlite3-(wal|shm|journal))\z/ # the site makes the first ones again by itself, and what the others hold is in the copy of their database
  TRIES = 3
  TAR = { "LC_ALL" => "en_US.UTF-8", "COPYFILE_DISABLE" => "1" }.freeze # on a Mac, tar stops at names with accents without the first, and adds files of its own without the second

  def initialize( folder )
    @folder = File.expand_path( folder )
  end

  def days
    File.directory?( @folder ) ? Dir.children( @folder ).grep( DAY ).sort : []
  end

  # saves what the folders hold as the state of a day, unless nothing has changed since the last one ; gives the day back, or nothing
  def take( sources, day )
    alone do
      last = days.last
      raise Error, "#{ last } is saved already" if last && day <= last

      before = last ? sums( last ) : {}
      after = {}
      build( day ) do |part|
        sources.each { |source| make_folders( folders( File.expand_path( source ) ), File.join( part, File.basename( source ) ) ) if File.directory?( source ) }
        each_file( sources ) { |file, name| after[ name ] = save( file, name, last, before, part ) }
        after.compact!
        after unless after == before
      end
    end
  end

  # what isn't as it was when the day was saved, in words
  def verify( day )
    list = sums( day )
    found = names( path( day ) )
    ( list.keys | found ).sort.filter_map do |name|
      next "#{ name } is missing" unless found.include?( name )
      next "#{ name } has been added" unless list.key?( name )
      "#{ name } has been altered" unless sum( path( day, name ) ) == list[ name ]
    end
  end

  # copies a day into a new folder, never over anything ; copies, and not links, which the site would write to
  def restore( day, target )
    raise Error, "#{ day } isn't saved" unless days.include?( day )
    raise Error, "#{ target } isn't empty" if File.exist?( target ) && !( File.directory?( target ) && Dir.empty?( target ) )

    make_folders( folders( path( day ) ), target )
    altered = sums( day ).reject do |name, sum|
      copy = File.join( target, name )
      next unless File.file?( path( day, name ) )
      FileUtils.mkdir_p( File.dirname( copy ) )
      FileUtils.cp( path( day, name ), copy, preserve: true )
      File.chmod( 0644, copy )
      sum( copy ) == sum
    end
    raise Error, "restored, but these aren't as they were: #{ altered.keys.join( ", " ) }" if altered.any?
    day
  end

  # brings the days that aren't here from where they are taken, "host:folder" or a folder. The days that are here are never touched, whatever has become of theirs there: what comes from there is taken for a stranger's
  def fetch( origin )
    alone do
      ( listen( origin, "ls", "." ).lines( chomp: true ).grep( DAY ).sort - days ).map do |day|
        last = days.reverse.find { |other| other < day }
        before = last ? sums( last ) : {}
        list = read_sums( listen( origin, "cat", "#{ day }.sha256" ) )
        build( day ) do |part|
          make_folders( listen( origin, "find", day, "-type", "d" ).force_encoding( "UTF-8" ).lines( chomp: true ).map { |folder| folder.delete_prefix( day ).delete_prefix( "/" ) }, part )
          new = list.reject { |name, sum| before[ name ] == sum && link( path( last, name ), File.join( part, name ) ) }
          bring( origin, day, new, part )
          list
        end
      end
    end
  end

  private
    def path( *names )
      File.join( @folder, *names )
    end

    def sum( file )
      Digest::SHA256.file( file ).hexdigest
    end

    def sums( day )
      read_sums( File.read( path( "#{ day }.sha256" ), encoding: "UTF-8" ) )
    end

    def read_sums( text )
      text.dup.force_encoding( "UTF-8" ).lines( chomp: true ).to_h do |line|
        sum, name = line.match( SUM )&.captures
        raise Error, "“#{ line }” is no line of a list" if name.nil? || outside?( name )
        [ name, sum ]
      end
    end

    def outside?( name )
      name.start_with?( "/" ) || name.split( "/" ).include?( ".." )
    end

    # every file under a folder, by its name from there, and every folder, the empty ones too: a repository of Git isn't one without them
    def names( folder )
      Find.find( folder ).reject { |file| File.lstat( file ).directory? }.map { |file| file.delete_prefix( "#{ folder }/" ) }
    end

    def folders( folder )
      Find.find( folder ).select { |file| File.lstat( file ).directory? }.map { |file| file.delete_prefix( folder ).delete_prefix( "/" ) }
    end

    def make_folders( names, target )
      raise Error, "a folder is outside of the day" if names.any? { |name| outside?( name ) }
      FileUtils.mkdir_p( names.map { |name| File.join( target, name ) } )
    end

    # one at a time
    def alone
      FileUtils.mkdir_p( @folder )
      File.open( path( ".lock" ), File::CREAT | File::RDWR ) do |lock|
        raise Error, "another one is at work" unless lock.flock( File::LOCK_EX | File::LOCK_NB )
        yield
      end
    end

    # a day is built under another name, and takes its own once it is whole ; the block gives its list, or nothing if there is nothing to keep
    def build( day )
      part = path( ".#{ day }.part" )
      FileUtils.rm_rf( part )
      FileUtils.mkdir_p( part )
      list = yield( part )
      return unless list

      File.write( path( "#{ day }.sha256" ), list.sort.map { |name, sum| "#{ sum }  #{ name }\n" }.join )
      File.rename( part, path( day ) )
      day
    ensure
      FileUtils.rm_rf( part )
    end

    def each_file( sources )
      sources = sources.map { |source| File.expand_path( source ) }
      raise Error, "two folders have the same name" if sources.uniq { |source| File.basename( source ) }.length < sources.length

      sources.each do |source|
        raise Error, "#{ source } isn't a folder" unless File.directory?( source )
        names( source ).sort.each do |name|
          next if name.match?( LEFT_OUT )
          raise Error, "#{ name.inspect } can't be listed" if name.include?( "\n" )
          file = File.join( source, name )
          next warn( "left out, neither a file nor a folder: #{ file }" ) if File.symlink?( file ) || ( File.exist?( file ) && !File.file?( file ) )
          yield( file, File.join( File.basename( source ), name ) )
        end
      end
    end

    # puts a file in the part, and gives its sum, or nothing if the site has deleted it meanwhile
    def save( file, name, last, before, part )
      copy = File.join( part, name )
      kept = path( last, name ) if before.key?( name ) && File.file?( path( last, name ) )
      return link( kept, copy ) && before[ name ] if kept && !file.match?( DATABASE ) && untouched?( file, kept )

      FileUtils.mkdir_p( File.dirname( copy ) )
      file.match?( DATABASE ) ? copy_database( file, copy ) : copy_file( file, copy )
      sum = sum( copy )
      kept && sum == before[ name ] ? link( kept, copy ) : File.chmod( 0444, copy )
      sum
    rescue Errno::ENOENT
      raise if File.exist?( file )
    end

    def untouched?( file, kept )
      now, then_ = File.stat( file ), File.stat( kept )
      now.size == then_.size && now.mtime == then_.mtime
    end

    def link( kept, copy )
      FileUtils.mkdir_p( File.dirname( copy ) )
      FileUtils.ln( kept, copy, force: true )
      true
    end

    def copy_file( from, to )
      TRIES.times do
        FileUtils.rm_f( to )
        FileUtils.cp( from, to, preserve: true )
        return if sum( from ) == sum( to )
      end
      raise Error, "#{ from } keeps changing"
    end

    # a database is copied by SQLite, whole even while the site writes to it, and without a write to its folder: one that keeps its writes aside (WAL) and that nobody has open can only be read there as one that never changes, which is checked afterwards
    def copy_database( from, to )
      address = "file:#{ from.gsub( /[%?#]/ ) { |character| "%%%02X" % character.ord } }"
      copy = path( ".database" )
      TRIES.times do
        FileUtils.rm_f( copy )
        still = File.binread( from, 1, 18 ) == "\x02" && !File.exist?( "#{ from }-wal" )
        stat = File.stat( from )
        sqlite( "#{ address }?#{ still ? "immutable=1" : "mode=ro" }", ".backup .database" )
        next if still && ( File.exist?( "#{ from }-wal" ) || File.stat( from ).mtime != stat.mtime )
        raise Error, "the copy of #{ from } is damaged" unless sqlite( "file:.database?immutable=1", "PRAGMA integrity_check" ).strip == "ok"
        return File.rename( copy, to )
      end
      raise Error, "#{ from } keeps changing"
    ensure
      FileUtils.rm_f( copy )
    end

    def sqlite( address, command )
      out, status = Open3.capture2e( "sqlite3", "-batch", "-init", "/dev/null", "-cmd", ".timeout 10000", address, command, chdir: @folder )
      raise Error, "SQLite: #{ out.strip }" unless status.success?
      out
    end

    # a command run in the origin's folder, there if it is on another machine
    def command_at( origin, folder, *words )
      host, there = origin.match( %r{\A([^/:]+):(.*)\z} )&.captures
      command = "cd #{ Shellwords.escape( host ? there.sub( /\A\z/, "." ) : File.expand_path( origin ) ) } && cd #{ Shellwords.escape( folder ) } && #{ Shellwords.join( words ) }"
      host ? [ "ssh", "--", host, command ] : [ "sh", "-c", command ]
    end

    def listen( origin, *words )
      out, status = Open3.capture2( *command_at( origin, ".", *words ) )
      raise Error, "#{ origin } doesn't answer" unless status.success?
      out
    end

    # the files come by tar, for their bytes and their dates, and get their names from the list, by their sums: on a Mac, tar rewrites the accents
    def bring( origin, day, new, part )
      return if new.empty?

      box = path( ".#{ day }.box" )
      FileUtils.rm_rf( box )
      FileUtils.mkdir_p( box )
      unpack( origin, day, new.keys, box )
      brought = names( box ).select { |name| File.lstat( File.join( box, name ) ).file? }.group_by { |name| sum( File.join( box, name ) ) }
      new.each do |name, sum|
        file = brought.fetch( sum, [] ).then { |same| same.delete( same.find { |other| other.unicode_normalize == name.unicode_normalize } || same.first ) }
        copy = File.join( part, name )
        raise Error, "#{ day } isn't what its list says: #{ name }" if file.nil? || File.exist?( copy )
        FileUtils.mkdir_p( File.dirname( copy ) )
        File.rename( File.join( box, file ), copy )
        File.chmod( 0444, copy )
      end
    ensure
      FileUtils.rm_rf( box ) if box
    end

    def unpack( origin, day, names, box )
      Open3.pipeline_w( [ TAR, *command_at( origin, day, "tar", "--format=pax", "-cf", "-", "--null", "-T", "-" ) ], [ TAR, "tar", "-xf", "-", "-C", box ] ) do |input, threads|
        input.write( names.join( "\0" ), "\0" )
        input.close
        raise Error, "#{ day } couldn't be brought" unless threads.all? { |thread| thread.value.success? }
      end
    end
end

#	snapshots.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
