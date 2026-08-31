require "test_helper"

# GitHub is a folder here, and its list is given
class MirrorTest < ActiveSupport::TestCase
  setup do
    @remote = Rails.root.join( "tmp/storage/remote_#{ Process.pid }" )
    @remote.mkpath
    FileUtils.cp_r( RepositoryTestHelper.sample, @remote.join( "sample.git" ) )
    @address, Mirror.address = Mirror.address, "#{ @remote }/%s.git"
    Repository.root.mkpath
  end

  teardown do
    Mirror.address = @address
    FileUtils.rm_rf( @remote )
  end

  test "the repositories of the list are copied, with their branches, their tags, their descriptions and the branch they open on" do
    assert update( [ repository( "sample", description: "a \"sample\"", default_branch: "other/branch" ) ] )

    sample = Repository.find( "sample" )
    assert_equal [ "main", "other/branch" ], sample.branches.map( &:name )
    assert_equal 2, sample.tags.size
    assert_equal "a \"sample\"", sample.description
    assert_equal "other/branch", sample.branch_default.name
    assert_empty Repository.root.children.map { |child| child.basename.to_s } - [ "sample.git" ]
  end

  test "what has changed since is copied again, a branch removed there being removed here" do
    update( [ repository( "sample" ) ] )
    RepositoryTestHelper.git( "branch", "-D", "other/branch", at: @remote.join( "sample.git" ) )
    RepositoryTestHelper.git( "update-ref", "refs/heads/main", "v1.0^{commit}", at: @remote.join( "sample.git" ) )
    update( [ repository( "sample" ) ] )

    sample = Repository.find( "sample" )
    assert_equal [ "main" ], sample.branches.map( &:name )
    assert_equal "second", sample.commit( sample.branch_default.sha ).subject
  end

  test "one that is no longer public there is no longer shown here, and is put aside whole" do
    update( [ repository( "sample" ) ] )
    update( [] )

    assert Repository.none?
    former = Repository.root.join( "former" ).children
    assert_equal 1, former.size
    assert former.first.join( "HEAD" ).file?
  end

  test "nothing changes when GitHub doesn't answer" do
    update( [ repository( "sample" ) ] )

    assert_not update( nil )
    assert_equal [ "sample" ], Repository.names
  end

  test "one that can't be copied doesn't keep the others from being" do
    update( [ repository( "missing" ), repository( "sample" ) ] )

    assert_equal [ "sample" ], Repository.names
  end

  test "a fork says whose it is" do
    update( [ repository( "sample", fork: true ) ], parent: "someone/sample" )

    assert_equal "someone/sample", Repository.find( "sample" ).fork_of
  end

  test "the job updates the mirror" do
    updated = false
    mirror = Object.new
    mirror.define_singleton_method( :update ) { updated = true }
    original = Mirror.method( :new )
    Mirror.define_singleton_method( :new ) { mirror }
    MirrorRepositoriesJob.perform_now

    assert updated
  ensure
    Mirror.define_singleton_method( :new, original )
  end

  private
    def repository( name, **others )
      { "name" => name, "default_branch" => "main", "description" => nil, "fork" => false }.merge( others.stringify_keys )
    end

    def update( list, parent: nil )
      mirror = Mirror.new
      mirror.define_singleton_method( :list ) { list }
      mirror.define_singleton_method( :ask ) { |_| { "parent" => { "full_name" => parent } } }
      mirror.update
    end
end

#	mirror_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
