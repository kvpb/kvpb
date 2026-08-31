require "test_helper"

class JournalFolderTest < ActiveSupport::TestCase
  test "a file is kept byte for byte, with the date it was last changed at" do
    bytes = Random.bytes( 5000 )
    written_at = Time.utc( 2020, 1, 2, 3, 4, 5.5r )
    name = JournalFolder.put( "zion.docx", bytes, written_at: written_at, sha256: Digest::SHA256.hexdigest( bytes ) )

    assert_equal "zion.docx", name
    assert_equal bytes, JournalFolder.read( name )
    assert_equal written_at, File.mtime( JournalFolder.path( name ) )
  end

  test "a file that isn't what was sent is refused, and nothing of it is left" do
    assert_raises( JournalFolder::Damaged ) { JournalFolder.put( "zion.md", "Zion", sha256: Digest::SHA256.hexdigest( "Zio" ) ) }
    assert_empty JournalFolder.names
  end

  test "no file ever takes the place of another one: the second of a name is told by the moment it came in" do
    JournalFolder.put( "zion.md", "first" )
    second = JournalFolder.put( "zion.md", "second" )

    assert_match( /\Azion~\d{8}T\d{6}\.\d{9}Z\.md\z/, second )
    assert_equal [ "first", "second" ], [ JournalFolder.read( "zion.md" ), JournalFolder.read( second ) ]
    assert_equal second, JournalFolder.latest( "zion.md" )
  end

  test "the same file sent twice is kept once, unless its name isn't the same, which tells something of it" do
    JournalFolder.put( "zion.md", "Zion" )

    assert_equal "zion.md", JournalFolder.put( "zion.md", "Zion" )
    assert_equal "zion.fr.md", JournalFolder.put( "zion.fr.md", "Zion" )
    assert_equal [ "zion.fr.md", "zion.md" ], JournalFolder.names
  end

  test "a former version sent again is the last one from then on" do
    JournalFolder.put( "canyon.jpg", "first" )
    JournalFolder.put( "canyon.jpg", "second" )
    third = JournalFolder.put( "canyon.jpg", "first" )

    assert_equal third, JournalFolder.latest( "canyon.jpg" )
    assert_equal "first", JournalFolder.read( JournalFolder.latest( "canyon.jpg" ) )
  end

  test "a name can't lead out of the folder, hide a file, or break the log" do
    assert_equal "passwd", JournalFolder.put( "../../etc/passwd", "a" )
    assert_equal "env", JournalFolder.put( ".env", "b" )
    assert_equal "ab.md", JournalFolder.put( "a\tb\n.md", "c" )
    assert_equal "d.md", JournalFolder.put( "C:\\Users\\k\\d.md", "d" )
    assert_equal [ JournalFolder.root.to_s ], JournalFolder.names.map { |name| JournalFolder.path( name ).dirname.to_s }.uniq
    assert_not JournalFolder.exist?( "../#{ JournalFolder.log.basename }" )
  end

  test "the log says what came in and what went out" do
    JournalFolder.put( "zion.md", "Zion" )
    JournalFolder.delete( "zion.md" )

    assert_equal [ [ "deleted", "zion.md", "4" ], [ "received", "zion.md", "4" ] ], JournalFolder.lines.map { |line| line[ 1..3 ] }
    assert_match( /\A\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{9}Z\z/, JournalFolder.lines.first.first )
  end

  test "or forgets a file with the file, when that is chosen" do
    Setting.current.update!( choices: { files_log: "pruned" } )
    JournalFolder.put( "zion.md", "Zion" )
    JournalFolder.put( "bryce.md", "Bryce" )
    JournalFolder.delete( "zion.md" )

    assert_equal [ [ "received", "bryce.md" ] ], JournalFolder.lines.map { |line| line[ 1..2 ] }
  end
end

#	journal_folder_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
