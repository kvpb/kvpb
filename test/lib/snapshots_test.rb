require "test_helper"
require "open3"

class SnapshotsTest < ActiveSupport::TestCase
  setup do
    @folder = Dir.mktmpdir( "snapshots", Rails.root.join( "tmp" ) )
    @site = File.join( @folder, "storage" )
    @saved = File.join( @folder, "saved" )
    write( "ab/photograph", "a photograph" )
    write( "journal/Un café.md", "# Un café" ) # one of the two ways to write é
    @snapshots = Snapshots.new( @saved )
  end

  teardown do
    FileUtils.chmod_R( "u+w", @folder )
    FileUtils.rm_rf( @folder )
  end

  test "the first day has everything, to the byte and to the nanosecond" do
    assert_equal "2026-12-23", @snapshots.take( [ @site ], "2026-12-23" )

    assert_equal [ "2026-12-23" ], @snapshots.days
    assert_equal "# Un café", File.read( saved( "2026-12-23", "journal/Un café.md" ) )
    assert_equal File.mtime( File.join( @site, "journal/Un café.md" ) ), File.mtime( saved( "2026-12-23", "journal/Un café.md" ) )
    assert_empty @snapshots.verify( "2026-12-23" )
  end

  test "nothing is saved when nothing has changed" do
    @snapshots.take( [ @site ], "2026-12-23" )

    assert_nil @snapshots.take( [ @site ], "2026-12-24" )
    assert_equal [ "2026-12-23" ], @snapshots.days
    assert_equal %w[ .lock 2026-12-23 2026-12-23.sha256 ], Dir.children( @saved ).sort
  end

  test "what hasn't changed is written once, and the days before stay as they were" do
    @snapshots.take( [ @site ], "2026-12-22" )
    write( "journal/Un café.md", "# Deux cafés" )
    @snapshots.take( [ @site ], "2026-12-23" )
    File.delete( File.join( @site, "journal/Un café.md" ) )
    @snapshots.take( [ @site ], "2026-12-24" )

    assert_equal 1, %w[ 2026-12-22 2026-12-23 2026-12-24 ].map { |day| File.stat( saved( day, "ab/photograph" ) ).ino }.uniq.length
    assert_equal "# Un café", File.read( saved( "2026-12-22", "journal/Un café.md" ) )
    assert_equal "# Deux cafés", File.read( saved( "2026-12-23", "journal/Un café.md" ) )
    assert_not File.exist?( saved( "2026-12-24", "journal/Un café.md" ) )
    assert( @snapshots.days.all? { |day| @snapshots.verify( day ).empty? } )
  end

  test "a file that has only been touched is still the same one" do
    @snapshots.take( [ @site ], "2026-12-23" )
    FileUtils.touch( File.join( @site, "ab/photograph" ) )

    assert_nil @snapshots.take( [ @site ], "2026-12-24" )
  end

  test "a database is saved whole while the site has it open and writes to it" do
    database = database_with( 3 )
    database.execute( "INSERT INTO words VALUES ( 'four' )" )
    assert File.size?( File.join( @site, "production.sqlite3-wal" ) )

    @snapshots.take( [ @site ], "2026-12-23" )

    assert_equal 4, count( saved( "2026-12-23", "production.sqlite3" ) )
    assert_not File.exist?( saved( "2026-12-23", "production.sqlite3-wal" ) )
    assert_nil @snapshots.take( [ @site ], "2026-12-24" )

    database.execute( "INSERT INTO words VALUES ( 'five' )" )
    assert_equal "2026-12-24", @snapshots.take( [ @site ], "2026-12-24" )
    assert_equal [ 4, 5 ], [ count( saved( "2026-12-23", "production.sqlite3" ) ), count( saved( "2026-12-24", "production.sqlite3" ) ) ]
  ensure
    database&.close
  end

  test "a database that nobody has open is saved from a folder that can't be written to, and nothing is left there" do
    database_with( 3 ).close
    before = Dir.children( @site ).sort
    File.chmod( 0555, @site )

    @snapshots.take( [ @site ], "2026-12-23" )

    assert_equal 3, count( saved( "2026-12-23", "production.sqlite3" ) )
    assert_equal before, Dir.children( @site ).sort
  end

  test "what the site makes again by itself isn't saved" do
    %w[ production_cache.sqlite3 production_queue.sqlite3 production_cable.sqlite3 production_cache.sqlite3-wal ].each { |name| write( name, "x" ) }

    @snapshots.take( [ @site ], "2026-12-23" )

    assert_equal %w[ ab journal ], Dir.children( File.join( @saved, "2026-12-23/storage" ) ).sort
  end

  test "several folders are saved under their names, unless they have the same one" do
    originals = File.join( @folder, "originals" )
    FileUtils.mkdir_p( originals )
    File.write( File.join( originals, "DSC_0001.NEF" ), "raw" )

    @snapshots.take( [ @site, originals ], "2026-12-23" )

    assert_equal "raw", File.read( File.join( @saved, "2026-12-23/originals/DSC_0001.NEF" ) )
    assert_raises( Snapshots::Error ) { @snapshots.take( [ @site, File.join( @saved, "2026-12-23/storage" ) ], "2026-12-24" ) }
    assert_raises( Snapshots::Error ) { @snapshots.take( [ File.join( @folder, "nowhere" ) ], "2026-12-24" ) }
  end

  test "a day is saved once, and never after a later one" do
    @snapshots.take( [ @site ], "2026-12-23" )
    write( "ab/photograph", "another photograph" )

    assert_raises( Snapshots::Error ) { @snapshots.take( [ @site ], "2026-12-23" ) }
    assert_raises( Snapshots::Error ) { @snapshots.take( [ @site ], "2026-12-22" ) }
    assert_equal "a photograph", File.read( saved( "2026-12-23", "ab/photograph" ) )
  end

  test "a day that couldn't be saved leaves nothing, and the next one is whole" do
    write( "broken.sqlite3", "SQLite format 3\u0000 but not much of one" )
    assert_raises( Snapshots::Error ) { @snapshots.take( [ @site ], "2026-12-23" ) }
    assert_equal %w[ .lock ], Dir.children( @saved )

    File.delete( File.join( @site, "broken.sqlite3" ) )
    assert_equal "2026-12-23", @snapshots.take( [ @site ], "2026-12-23" )
  end

  test "two can't work at once" do
    FileUtils.mkdir_p( @saved )
    File.open( File.join( @saved, ".lock" ), File::CREAT | File::RDWR ) do |lock|
      lock.flock( File::LOCK_EX )
      assert_raises( Snapshots::Error ) { @snapshots.take( [ @site ], "2026-12-23" ) }
    end
  end

  test "verify says what has been altered, taken away and added since" do
    write( "ab/other", "x" )
    @snapshots.take( [ @site ], "2026-12-23" )
    alter( "2026-12-23", "ab/photograph" )
    File.delete( saved( "2026-12-23", "ab/other" ) )
    File.write( saved( "2026-12-23", "ab/new" ), "x" )

    assert_equal [ "storage/ab/new has been added", "storage/ab/other is missing", "storage/ab/photograph has been altered" ], @snapshots.verify( "2026-12-23" )
  end

  test "a day is restored into a new folder, which can be written to without touching what is saved" do
    database_with( 3 ).close
    @snapshots.take( [ @site ], "2026-12-23" )
    back = File.join( @folder, "back" )

    @snapshots.restore( "2026-12-23", back )
    File.write( File.join( back, "storage/ab/photograph" ), "written over" )
    SQLite3::Database.new( File.join( back, "storage/production.sqlite3" ) ) { |database| database.execute( "DELETE FROM words" ) }

    assert_equal "# Un café", File.read( File.join( back, "storage/journal/Un café.md" ) )
    assert_equal File.mtime( File.join( @site, "journal/Un café.md" ) ), File.mtime( File.join( back, "storage/journal/Un café.md" ) )
    assert_equal 3, count( saved( "2026-12-23", "production.sqlite3" ) )
    assert_empty @snapshots.verify( "2026-12-23" )
  end

  test "nothing is restored over anything, and what was altered is said" do
    @snapshots.take( [ @site ], "2026-12-23" )
    assert_raises( Snapshots::Error ) { @snapshots.restore( "2026-12-23", @site ) }
    assert_raises( Snapshots::Error ) { @snapshots.restore( "2026-12-22", File.join( @folder, "back" ) ) }

    alter( "2026-12-23", "ab/photograph" )
    error = assert_raises( Snapshots::Error ) { @snapshots.restore( "2026-12-23", File.join( @folder, "back" ) ) }
    assert_match "storage/ab/photograph", error.message
    assert_equal "# Un café", File.read( File.join( @folder, "back/storage/journal/Un café.md" ) )
  end

  test "the days that are missing are brought from elsewhere, and what hasn't changed is linked there too" do
    @snapshots.take( [ @site ], "2026-12-22" )
    away = Snapshots.new( File.join( @folder, "away" ) )
    assert_equal [ "2026-12-22" ], away.fetch( @saved )

    write( "ab/other", "x" )
    @snapshots.take( [ @site ], "2026-12-23" )
    assert_equal [ "2026-12-23" ], away.fetch( @saved )

    assert_empty away.fetch( @saved )
    assert_equal %w[ 2026-12-22 2026-12-23 ], away.days
    assert( away.days.all? { |day| away.verify( day ).empty? } )
    assert_equal 1, away.days.map { |day| File.stat( File.join( @folder, "away", day, "storage/ab/photograph" ) ).ino }.uniq.length
    assert_equal File.mtime( File.join( @site, "journal/Un café.md" ) ), File.mtime( File.join( @folder, "away/2026-12-22/storage/journal/Un café.md" ) )
  end

  test "a name is brought as it is written, whichever way its accents are" do
    write( "journal/De\u0301ja\u0300.md", "décomposé" )
    write( "journal/D\u00E9j\u00E0 vu.md", "composé" )
    write( "journal/日本語 'quoted' \"twice\" $HOME.md", "x" )
    @snapshots.take( [ @site ], "2026-12-23" )

    away = Snapshots.new( File.join( @folder, "away" ) )
    away.fetch( @saved )

    assert_equal Dir.children( File.join( @site, "journal" ) ).sort, Dir.children( File.join( @folder, "away/2026-12-23/storage/journal" ) ).sort
  end

  test "the empty folders are saved, brought and restored with the rest" do
    FileUtils.mkdir_p( File.join( @site, "repositories/files.git/refs/heads" ) )
    @snapshots.take( [ @site ], "2026-12-23" )
    away = Snapshots.new( File.join( @folder, "away" ) )
    away.fetch( @saved )
    away.restore( "2026-12-23", File.join( @folder, "back" ) )

    assert( [ "saved/2026-12-23", "away/2026-12-23", "back" ].all? { |place| File.directory?( File.join( @folder, place, "storage/repositories/files.git/refs/heads" ) ) } )
  end

  test "whoever has wrecked the origin can't reach the days brought before, nor have wrecked ones brought" do
    @snapshots.take( [ @site ], "2026-12-22" )
    away = Snapshots.new( File.join( @folder, "away" ) )
    away.fetch( @saved )

    alter( "2026-12-22", "ab/photograph" )
    write( "ab/other", "x" )
    @snapshots.take( [ @site ], "2026-12-23" )
    alter( "2026-12-23", "ab/other" )

    assert_raises( Snapshots::Error ) { away.fetch( @saved ) }
    assert_equal [ "2026-12-22" ], away.days
    assert_empty away.verify( "2026-12-22" )
    assert_equal %w[ .lock 2026-12-22 2026-12-22.sha256 ], Dir.children( File.join( @folder, "away" ) ).sort
  end

  test "a list that leads out of its folder, or a link in place of a file, is refused" do
    @snapshots.take( [ @site ], "2026-12-23" )
    list = File.join( @saved, "2026-12-23.sha256" )
    honest = File.read( list )
    away = Snapshots.new( File.join( @folder, "away" ) )

    [ "../../storage/ab/photograph", "/etc/hosts" ].each do |name|
      File.write( list, honest + "#{ "0" * 64 }  #{ name }\n" )
      assert_raises( Snapshots::Error ) { away.fetch( @saved ) }
    end

    File.write( list, honest )
    File.delete( saved( "2026-12-23", "ab/photograph" ) )
    File.symlink( File.join( @site, "ab/photograph" ), saved( "2026-12-23", "ab/photograph" ) )
    assert_raises( Snapshots::Error ) { away.fetch( @saved ) }
    assert_empty away.days
  end

  test "the command does all of it by itself, without Rails" do
    yesterday = ( Date.today - 1 ).iso8601
    back = File.join( @folder, "back" )

    assert_equal "#{ yesterday } saved\n", snapshot( "take", @saved, @site )
    assert_equal "#{ yesterday }\n", snapshot( "list", @saved )
    assert_equal "everything is as it was saved\n", snapshot( "verify", @saved )
    assert_equal "#{ yesterday } brought\n", snapshot( "fetch", @saved, File.join( @folder, "away" ) )
    assert_equal "#{ yesterday } restored in #{ back }\n", snapshot( "restore", @saved, yesterday, back )
    assert_equal "a photograph", File.read( File.join( back, "storage/ab/photograph" ) )

    assert_match "is saved already", snapshot( "take", @saved, @site, fails: true )
    alter( yesterday, "ab/photograph" )
    assert_match "storage/ab/photograph has been altered", snapshot( "verify", @saved, fails: true )
    assert_match "bin/snapshot take", snapshot( "take", fails: true )
  end

  test "the list is one that shasum reads" do
    @snapshots.take( [ @site ], "2026-12-23" )
    _, status = Open3.capture2e( "shasum", "-a", "256", "-c", "../2026-12-23.sha256", chdir: File.join( @saved, "2026-12-23" ) )
    assert status.success?
  end

  private
    def write( name, words )
      FileUtils.mkdir_p( File.dirname( File.join( @site, name ) ) )
      File.write( File.join( @site, name ), words )
    end

    def saved( day, name )
      File.join( @saved, day, "storage", name )
    end

    def alter( day, name )
      stat = File.stat( saved( day, name ) )
      File.chmod( 0644, saved( day, name ) )
      File.write( saved( day, name ), "wrecked" )
      File.utime( stat.atime, stat.mtime, saved( day, name ) )
    end

    def database_with( rows )
      SQLite3::Database.new( File.join( @site, "production.sqlite3" ) ).tap do |database|
        database.execute( "PRAGMA journal_mode = WAL" )
        database.execute( "CREATE TABLE words ( word TEXT )" )
        rows.times { |row| database.execute( "INSERT INTO words VALUES ( ? )", [ row.to_s ] ) }
      end
    end

    def count( file )
      SQLite3::Database.new( "file:#{ file }?immutable=1", flags: SQLite3::Constants::Open::READONLY | SQLite3::Constants::Open::URI ) { |database| return database.get_first_value( "SELECT COUNT( * ) FROM words" ) }
    end

    def snapshot( *words, fails: false )
      out, faults, status = Open3.capture3( { "RUBYOPT" => nil, "BUNDLE_GEMFILE" => nil, "RUBYLIB" => nil, "LC_ALL" => "C" }, Rails.root.join( "bin/snapshot" ).to_s, *words )
      assert_equal !fails, status.success?, faults
      fails ? faults : out
    end
end

#	snapshots_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
