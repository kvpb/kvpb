require "test_helper"

class SourceFileTest < ActiveSupport::TestCase
  setup do
    @repository = create_repository
    @sha = @repository.branch_default.sha
  end

  test "a file of code has its language and its lines, the end of the last not being one more" do
    file = file_at( "src/main.c" )

    assert_equal "C", file.language.name
    assert file.shown?
    assert_equal 7, file.count_lines
    assert_equal 6, file.count_lines_filled
    assert file.lines.all?( &:html_safe? )
  end

  test "a picture and a file of bytes aren't texts" do
    assert file_at( "picture.png" ).picture?
    assert file_at( "picture.png" ).binary?
    assert_not file_at( "picture.png" ).shown?
    assert_not file_at( "LICENSE" ).picture?
  end

  test "a text to be read is told from code" do
    assert file_at( "README.md" ).markdown?
    assert_not file_at( "script.rb" ).markdown?
  end

  test "a file that is too large isn't shown" do
    entry = @repository.entry( @sha, "LICENSE" )
    entry.size = Repository::SIZE_SHOWN + 1

    assert_not SourceFile.new( @repository, @sha, entry ).shown?
  end

  private
    def file_at( path )
      SourceFile.new( @repository, @sha, @repository.entry( @sha, path ) )
    end
end

#	source_file_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
