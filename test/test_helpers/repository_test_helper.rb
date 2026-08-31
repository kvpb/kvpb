require "open3"

# A repository of the tests' own, with all that git may hold: it is made once for each process, and copied for each test that asks for it
module RepositoryTestHelper
  AWKWARD = "it's <b> & \"co\" #1 100%.txt".freeze
  LICENSE = "Permission to use, copy, modify, and distribute this software and its documentation for any purpose\nand without fee is hereby granted.\n".freeze

  def self.place
    Rails.root.join( "tmp/storage/repository_sample_#{ Process.pid }" )
  end

  def self.clean
    FileUtils.rm_rf( place )
  end

  def self.git( *words, at:, on: "2020-01-02T03:04:05Z" )
    environment = { "GIT_CONFIG_GLOBAL" => File::NULL, "GIT_CONFIG_NOSYSTEM" => "1", "GIT_AUTHOR_DATE" => on, "GIT_COMMITTER_DATE" => on }
    out, status = Open3.capture2e( environment, "git", "-C", at.to_s, "-c", "user.name=First Author", "-c", "user.email=first@example.com", "-c", "protocol.file.allow=always", *words )
    raise out unless status.success?

    out.strip
  end

  def self.sample
    return place.join( "sample.git" ) if place.join( "sample.git" ).directory?

    work = place.join( "work" )
    write = ->( path, text ) { work.join( path ).tap { |file| file.dirname.mkpath }.binwrite( text ) }
    commit = ->( words, on ) { git( "add", "-A", at: work ) && git( "commit", "-q", "-m", words, at: work, on: on ) }
    work.mkpath
    git( "init", "-q", "-b", "main", at: work )

    write.( "README.md", "# Sample\n\nSee [the code](src/main.c), [the site](https://example.com/) and [this](javascript:alert(1)).\n\n![a dot](picture.png)\n\n<script>alert( 1 )</script>\n" )
    write.( "LICENSE", LICENSE )
    write.( "src/main.c", "#include <stdio.h>\n\nint main( void )\n{\n\tprintf( \"hello & <goodbye>\\n\" ); // said\n\treturn ( 0 );\n}\n" )
    write.( "src/deep/er/notes.txt", "one\ntwo\nthree\nfour\nfive\nsix\nseven\neight\n" )
    write.( ".hidden", "nothing\n" )
    write.( "picture.png", "\x89PNG\r\n\x1A\n\0\0\0" )
    write.( AWKWARD, "awkward\n" )
    commit.( "first\n\nIts body.", "2020-01-02T03:04:05Z" )

    write.( "src/main.c", work.join( "src/main.c" ).read.sub( "goodbye", "farewell" ) )
    work.join( "src/deep/er/notes.txt" ).rename( work.join( "src/deep/er/renamed.txt" ) )
    commit.( "second", "2021-01-02T03:04:05Z" )
    git( "tag", "-a", "v1.0", "-m", "the first version", at: work, on: "2021-01-03T03:04:05Z" )
    git( "tag", "light", at: work )

    git( "checkout", "-q", "-b", "other/branch", at: work )
    work.join( ".hidden" ).delete
    commit.( "hidden file deleted", "2022-01-02T03:04:05Z" )
    git( "checkout", "-q", "-b", "lost", at: work )
    write.( "lost.txt", "lost\n" )
    commit.( "lost", "2022-02-02T03:04:05Z" )

    git( "checkout", "-q", "main", at: work )
    write.( "script.rb", "# a script, longer than the C there is, so that Ruby comes first\nputs \"<%= 1 %>\"\nputs \"said twice, for the same reason\"\n" )
    write.( ".gitmodules", "[submodule \"kept\"]\n\tpath = kept\n\turl = git@example.com:first/kept.git\n" )
    work.join( "link" ).make_symlink( "README.md" )
    git( "add", "-A", at: work )
    git( "update-index", "--add", "--cacheinfo", "160000,#{ "ab" * 20 },kept", at: work )
    git( "commit", "-q", "-m", "a script, a link and a submodule", at: work, on: "2023-01-02T03:04:05Z" )
    git( "merge", "-q", "--no-ff", "-m", "other/branch merged", "other/branch", at: work, on: "2024-01-02T03:04:05Z" )

    lost = git( "rev-parse", "lost", at: work )
    git( "clone", "-q", "--bare", ".", place.join( "sample.git" ).to_s, at: work )
    git( "branch", "-D", "lost", at: place.join( "sample.git" ) )
    place.join( "lost" ).write( lost )
    place.join( "sample.git" )
  end

  def create_repository( name = "sample" )
    Repository.root.mkpath
    FileUtils.cp_r( RepositoryTestHelper.sample, Repository.root.join( "#{ name }.git" ) )
    Repository.find( name )
  end

  # as in production, where what is worked out from a commit is kept
  def with_cache
    kept, Rails.cache = Rails.cache, ActiveSupport::Cache::MemoryStore.new
    yield
  ensure
    Rails.cache = kept
  end

  # a commit no branch and no tag leads to any more
  def sha_lost
    RepositoryTestHelper.place.join( "lost" ).read
  end
end

#	repository_test_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
