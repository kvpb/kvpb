require "test_helper"

class RepositoryTest < ActiveSupport::TestCase
  setup { @repository = create_repository }

  test "there is none before the first, and one is found by its name alone" do
    assert_not Repository.none?
    assert_equal [ "sample" ], Repository.all.map( &:name )
    [ "nothing", "", "..", "../sample", "sample/../sample", "sample.git", "sample\0", nil ].each { |name| assert_raises( Repository::Missing, name.inspect ) { Repository.find( name ) } }

    FileUtils.rm_rf( Repository.root )
    assert Repository.none?
    assert_empty Repository.all
  end

  test "a name may begin with a dot, and what the mirror hasn't finished isn't one" do
    create_repository( ".files" )
    Repository.root.join( ".new.new" ).mkpath

    assert_equal [ ".files", "sample" ], Repository.all.map( &:name ).sort
  end

  test "one without a commit isn't in the list" do
    RepositoryTestHelper.git( "init", "-q", "--bare", Repository.root.join( "empty.git" ).to_s, at: Repository.root )

    assert_equal [ "sample" ], Repository.all.map( &:name )
  end

  test "the list begins with the one worked on last" do
    older = create_repository( "older" )
    RepositoryTestHelper.git( "update-ref", "refs/heads/main", "v1.0^{commit}", at: older.path )
    RepositoryTestHelper.git( "branch", "-D", "other/branch", at: older.path )

    assert_equal [ "sample", "older" ], Repository.all.map( &:name )
  end

  test "it knows its branches, its tags and the branch it opens on" do
    assert_equal [ "main", "other/branch" ], @repository.branches.map( &:name )
    assert_equal [ "light", "v1.0" ], @repository.tags.map( &:name ).sort
    assert_equal "main", @repository.branch_default.name
    # a tag that is an object of its own stands for the commit it is put on
    assert_equal @repository.tags.map( &:sha ).uniq.size, 1
    assert_equal "second", @repository.commit( @repository.tags.first.sha ).subject
  end

  test "a branch that has moved is seen at once, however long the others are kept" do
    with_cache do
      before = Repository.new( "sample" ).branch_default.sha
      RepositoryTestHelper.git( "update-ref", "refs/heads/main", "v1.0^{commit}", at: @repository.path )

      assert_not_equal before, Repository.new( "sample" ).branch_default.sha
    end
  end

  test "an address is a branch, a tag or a commit, then a path, whatever slashes are in either" do
    main = @repository.branch_default.sha

    assert_equal [ "main", main, "src/main.c" ], @repository.locate( "main/src/main.c" )
    assert_equal [ "other/branch", "src" ], @repository.locate( "other/branch/src" ).values_at( 0, 2 )
    assert_equal [ "v1.0", "" ], @repository.locate( "v1.0" ).values_at( 0, 2 )
    assert_equal [ main.first( 10 ), main, "LICENSE" ], @repository.locate( "#{ main.first( 10 ) }/LICENSE" )
    [ "nothing/src", "main/../../etc/passwd", "main/./src", "HEAD", "--help", "main~1", "" ].each { |address| assert_raises( Repository::Missing, address ) { @repository.locate( address ) } }
  end

  test "a commit that no branch and no tag leads to any more isn't shown" do
    assert_raises( Repository::Missing ) { @repository.resolve( sha_lost ) }
    assert_raises( Repository::Missing ) { @repository.locate( "#{ sha_lost }/lost.txt" ) }
    assert_equal @repository.branch_default.sha, @repository.resolve( @repository.branch_default.sha.first( 8 ) )
  end

  test "a folder has its folders first, and each has the last commit that changed it" do
    entries = @repository.tree( @repository.branch_default.sha )

    assert_equal [ "kept", "src", ".gitmodules", RepositoryTestHelper::AWKWARD, "LICENSE", "link", "picture.png", "README.md", "script.rb" ], entries.map( &:name )
    assert_equal "second", entries.find { |entry| entry.name == "src" }.commit.subject
    assert_equal "first", entries.find { |entry| entry.name == "LICENSE" }.commit.subject
    assert_equal :commit, entries.first.kind
    assert_equal [ "src/deep", "src/main.c" ], @repository.tree( @repository.branch_default.sha, "src" ).map( &:path )
  end

  test "what is in a folder isn't in another, and a missing path is missing" do
    sha = @repository.branch_default.sha

    assert_equal :tree, @repository.kind( sha, "" )
    assert_equal :tree, @repository.kind( sha, "src" )
    assert_equal :blob, @repository.kind( sha, "src/main.c" )
    [ "main.c", "nothing", ".hidden" ].each { |path| assert_raises( Repository::Missing, path ) { @repository.kind( sha, path ) } }
  end

  test "it knows where its submodules come from" do
    assert_equal( { "kept" => "git@example.com:first/kept.git" }, @repository.submodules( @repository.branch_default.sha ) )
    assert_equal( {}, @repository.submodules( @repository.tags.first.sha ) )
  end

  test "the history goes from the last commit to the first, a page at a time, or for one file alone" do
    sha = @repository.branch_default.sha
    commits, more = @repository.commits( sha )

    assert_equal [ "other/branch merged", "a script, a link and a submodule", "hidden file deleted", "second", "first" ], commits.map( &:subject )
    assert_not more
    assert commits.first.merge?
    assert_equal "Its body.", commits.last.body.strip
    assert_equal "First Author", commits.last.author
    assert_equal Time.utc( 2020, 1, 2, 3, 4, 5 ), commits.last.written_at
    assert_equal [ "second", "first" ], @repository.commits( sha, "src/main.c" ).first.map( &:subject )
    assert_equal 5, @repository.count_commits( sha )
    assert_empty @repository.commits( sha, page: 2 ).first
  end

  test "a commit's changes are its files, their numbers of lines and the lines themselves" do
    changes = @repository.changes( @repository.tags.first.sha )

    assert_equal [ "src/deep/er/renamed.txt", "src/main.c" ], changes.map( &:path )
    assert_equal "src/deep/er/notes.txt", changes.first.path_former
    assert_equal [ [ 0, 0 ], [ 1, 1 ] ], changes.map { |change| [ change.additions, change.deletions ] }
    assert_includes changes.last.patch, "+\tprintf( \"hello & <farewell>\\n\" ); // said"
  end

  test "the first commit is compared with nothing, and a binary file has no lines" do
    first = @repository.commits( @repository.branch_default.sha ).first.last
    changes = @repository.changes( first.sha )

    assert_equal 7, changes.size
    assert changes.find { |change| change.path == "picture.png" }.binary
    assert_equal 8, changes.find { |change| change.path == "src/deep/er/notes.txt" }.additions
  end

  test "a deleted file and a submodule are told from the others" do
    deletion = @repository.commits( @repository.branch_default.sha ).first.find { |commit| commit.subject == "hidden file deleted" }
    addition = @repository.commits( @repository.branch_default.sha ).first.find { |commit| commit.subject.start_with?( "a script" ) }

    assert_equal [ true ], @repository.changes( deletion.sha ).map( &:deleted )
    changes = @repository.changes( addition.sha ).index_by( &:path )
    assert_equal "ab" * 20, changes[ "kept" ].submodule
    assert_nil changes[ "script.rb" ].submodule
    assert_not changes[ "script.rb" ].deleted
  end

  test "each run of a file's lines has the commit that wrote it" do
    runs = @repository.blame( @repository.branch_default.sha, "src/main.c" )

    assert_equal [ [ "first", 4 ], [ "second", 1 ], [ "first", 2 ] ], runs.map { |commit, count| [ commit.subject, count ] }
    assert_equal 2021, runs.second.first.written_at.year
  end

  test "it knows who wrote it, in what, and under which license" do
    sha = @repository.branch_default.sha

    assert_equal [ [ "First Author", 5 ] ], @repository.contributors( sha )
    assert_equal [ :ruby, :c ], @repository.languages( sha ).map( &:language )
    assert_in_delta 1, @repository.languages( sha ).sum( &:part )
    assert_equal [ "LICENSE", "HPND" ], @repository.license( sha )
    assert_equal "README.md", @repository.readme( @repository.tree( sha ) ).name
  end

  test "a year of weeks has the commits of each" do
    weeks = @repository.weeks( @repository.branch_default.sha, now: Time.utc( 2024, 1, 5 ) )

    assert_equal 52, weeks.size
    assert_equal 1, weeks.last
    assert_equal 1, weeks.sum
  end

  test "words are found in the files as they are written, never as a pattern or an option" do
    sha = @repository.branch_default.sha

    assert_equal [ [ "src/main.c", 5, "printf( \"hello & <farewell>\\n\" ); // said" ] ], @repository.search( sha, "FAREWELL" )
    [ "h.llo", "a", " ", "", nil, "--open-files-in-pager=touch" ].each { |words| assert_empty @repository.search( sha, words ), words.inspect }
  end

  test "an archive is of the files as they were at a commit" do
    assert @repository.archive( @repository.branch_default.sha, "zip", "sample-main" ).start_with?( "PK" )
  end

  test "its description is what git keeps of it, and a fork is one of a name git can have" do
    assert_equal "", @repository.description
    @repository.path.join( "description" ).write( "a sample\n" )
    assert_equal "a sample", Repository.find( "sample" ).description

    assert_equal "", @repository.fork_of
    @repository.path.join( "fork" ).write( "someone/sample" )
    assert_equal "someone/sample", Repository.find( "sample" ).fork_of
    @repository.path.join( "fork" ).write( "\"><script>" )
    assert_equal "", Repository.find( "sample" ).fork_of
  end

  test "a text in another encoding than UTF-8 is read all the same" do
    assert_equal "déjà", @repository.text_of( "déjà".encode( "ISO-8859-1" ).b )
    assert_equal "déjà", @repository.text_of( "\uFEFFdéjà".b )
    assert_equal "déjà", @repository.text_of( "\uFEFFdéjà".encode( "UTF-16LE" ).b )
  end
end

#	repository_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
