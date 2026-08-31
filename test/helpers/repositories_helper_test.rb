require "test_helper"

class RepositoriesHelperTest < ActionView::TestCase
  include ApplicationHelper
  include ManualTranslation

  # nobody is signed in
  def admin? = false

  setup do
    @repository = create_repository
    @revision = "main"
    @sha = @repository.branch_default.sha
    @path = ""
  end

  teardown { Current.language = nil }

  test "an address has the branch, then the path" do
    assert_equal "/code/sample/tree/main", code_page_path( :tree )
    assert_equal "/code/sample/blob/other/branch/src/main.c", code_page_path( :blob, "other/branch", "src/main.c" )
  end

  test "another branch keeps the path, or opens at its root when the path isn't in it" do
    other = @repository.branches.find { |branch| branch.name == "other/branch" }

    @path = "src/main.c"
    assert_equal "/code/sample/blob/other/branch/src/main.c", code_page_path_at( :blob, other )
    @path = "script.rb"
    assert_equal "/code/sample/tree/other/branch", code_page_path_at( :blob, other )
    assert_equal "/code/sample/tree/other/branch", code_page_path_at( :blame, other )
    assert_equal "/code/sample/commits/other/branch", code_page_path_at( :commits, other )
  end

  test "a path is taken a folder at a time" do
    assert_equal [ [ "a", "a" ], [ "b", "a/b" ], [ "c.d", "a/b/c.d" ] ], path_steps( "a/b/c.d" )
    assert_empty path_steps( "" )
  end

  test "an age is in the largest whole unit, in the words of each language" do
    now = Time.utc( 2026, 6, 15, 12 )
    { 0 => "1 second ago", 59 => "59 seconds ago", 60 => "1 minute ago", 7_199 => "1 hour ago", 7_200 => "2 hours ago", 86_400 => "1 day ago", 8 * 86_400 => "1 week ago", 40 * 86_400 => "1 month ago", 800 * 86_400 => "2 years ago" }.each do |seconds, words|
      assert_equal words, age_words( now - seconds, now: now )
    end
    { "fr" => "il y a 3 mois", "de" => "vor 3 Monaten", "ja" => "3か月前" }.each do |language, words|
      Current.language = language
      assert_equal words, age_words( now - 100 * 86_400, now: now )
    end
  end

  test "every unit has its words in every language, one and many" do
    RepositoriesHelper::AGES.each do |unit, _|
      [ "%{count} #{ unit } ago", "%{count} #{ unit }s ago" ].each { |words| assert_equal %i[ de fr ja ], ManualTranslation::WORDS.fetch( words ).keys.sort, words }
    end
  end

  test "a date to come is a day, and so is any other when that is chosen" do
    assert_includes code_time( Time.utc( 2999, 5, 28 ) ), ">May 28, 2999<"
    assert_includes code_time( 3.days.ago ), ">3 days ago<"

    Setting.current.update!( choices: { code_dates: "date" } )
    assert_no_match( /ago/, code_time( 3.days.ago ) )
    assert_nil code_time( nil )
  end

  test "numbers and sizes are written as each language writes them" do
    {
      nil => [ "1,234,567", "0\u00A0bytes", "1\u00A0byte", "1.5\u00A0KB", "12\u00A0MB" ], "fr" => [ "1\u202F234\u202F567", "0\u00A0octet", "1\u00A0octet", "1,5\u00A0ko", "12\u00A0Mo" ],
      "de" => [ "1.234.567", "0\u00A0B", "1\u00A0B", "1,5\u00A0KB", "12\u00A0MB" ]
    }.each do |language, written|
      Current.language = language
      assert_equal written, [ number_written( 1_234_567 ), *[ 0, 1, 1536, 12 * 1024**2 ].map { |bytes| size_written( bytes ) } ], language
    end
  end

  test "a count is of one thing or of many" do
    assert_dom_equal "<span>1 file</span>", count_of( 1, "file" )
    assert_dom_equal "<span>1,000 lines</span>", count_of( 1000, "line" )
    Current.language = "fr"
    assert_dom_equal "<span lang=\"fr\">2 fichiers</span>", count_of( 2, "file" )
  end

  test "a text is formatted: its links and pictures lead to its repository, and nothing in it acts" do
    html = formatted_text( SourceFile.new( @repository, @sha, @repository.entry( @sha, "README.md" ) ) )

    assert_includes html, "href=\"/code/sample/blob/main/src/main.c\""
    assert_includes html, "src=\"/code/sample/raw/main/picture.png\""
    assert_includes html, "href=\"https://example.com/\""
    assert_no_match( /<script|javascript:/i, html )
  end

  test "each line of a patch has its numbers and its side" do
    change = @repository.changes( @repository.tags.first.sha ).last
    lines = patch_lines( change )

    assert_equal %i[ hunk kept kept kept removed added kept kept ], lines.map( &:first )
    assert_equal [ [ nil, nil ], [ 2, 2 ], [ 3, 3 ], [ 4, 4 ], [ 5, nil ], [ nil, 5 ], [ 6, 6 ], [ 7, 7 ] ], lines.map { |line| line[ 1, 2 ] }
    assert_includes lines[ 5 ].last, "farewell"
  end

  test "a submodule leads to where it comes from, or to the repository itself when it is one of these" do
    assert_equal "https://example.com/first/kept", submodule_address( "kept", "ab" * 20, @sha )
    assert_nil submodule_address( "nothing", "ab" * 20, @sha )

    @repository.define_singleton_method( :submodules ) { |_| { "kept" => "https://github.com/kvpb/sample.git", "bad" => "javascript:alert(1)", "worse" => "https://example.com/\"onclick=" } }
    assert_equal "/code/sample/tree/#{ "ab" * 20 }", submodule_address( "kept", "ab" * 20, @sha )
    assert_nil submodule_address( "bad", "ab" * 20, @sha )
    assert_nil submodule_address( "worse", "ab" * 20, @sha )
  end

  test "the words looked for are marked, and the rest of the line stays text" do
    assert_equal "a &lt;b&gt; <mark>C.</mark> cc", marked( "a <b> C. cc", "c." )
  end

  test "a fork says whose it is, in the order of each language" do
    @repository.path.join( "fork" ).write( "someone/sample" )
    fork = Repository.find( "sample" )

    assert_dom_equal "<p class=\"repository_fork\" lang=\"en\">fork of <a lang=\"en\" href=\"https://github.com/someone/sample\">someone/sample</a></p>", fork_line( fork )
    Current.language = "ja"
    assert_match( %r{</a>のフォーク</p>\z}, fork_line( fork ) )
  end

  test "a year of commits is a bar for each week that has some" do
    graph = activity_graph( [ 0, 2, 0, 4 ] )

    assert_equal 2, graph.scan( "<rect" ).size
    assert_includes graph, "<title>6 commits</title>"
    assert_equal 0, activity_graph( [ 0 ] * 52 ).scan( "<rect" ).size
  end
end

#	repositories_helper_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
