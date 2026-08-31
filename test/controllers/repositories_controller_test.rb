require "test_helper"

class RepositoriesControllerTest < ActionDispatch::IntegrationTest
  test "without a repository a visitor is led to the front, and Karl is not" do
    get code_path
    assert_redirected_to root_path
    get "/code/sample"
    assert_redirected_to root_path

    sign_in_as( users( :one ) )
    get code_path
    assert_response :success
  end

  test "the list has each repository, its language and its last date, ten to a page" do
    11.times { |number| create_repository( "sample#{ number }" ) }

    get code_path
    assert_response :success
    assert_select "#repositories li", 10
    assert_select "#repositories li .language_ruby", 10
    assert_select "#footer_menu a[href='/code?page=2'], .footer_menu a[href='/code?page=2'], a[href='/code?page=2']", 1

    get code_path( page: 2 )
    assert_select "#repositories li", 1
    get code_path( page: 999 )
    assert_select "#repositories li", 1
  end

  test "a fork is left out of the list unless that is chosen, and says whose it is" do
    create_repository
    create_repository( "forked" ).path.join( "fork" ).write( "someone/forked" )

    get code_path
    assert_select "#repositories h2 a", text: "forked", count: 0

    Setting.current.update!( choices: { code_forks: "shown" } )
    get code_path
    assert_select "#repositories h2 a", text: "forked", count: 1
    assert_select ".repository_fork a[href='https://github.com/someone/forked']", 1
  end

  test "every page there is answers, in every language" do
    repository = create_repository
    sha = repository.branch_default.sha
    addresses = [
      "/code", "/code/sample", "/code/sample/tree/main", "/code/sample/tree/main/src", "/code/sample/tree/other/branch", "/code/sample/tree/v1.0", "/code/sample/tree/#{ sha }",
      "/code/sample/blob/main/src/main.c", "/code/sample/blob/main/README.md", "/code/sample/blob/main/README.md?plain=1", "/code/sample/blob/main/picture.png", "/code/sample/blob/main/link", "/code/sample/blob/main/LICENSE",
      "/code/sample/blob/main/#{ ERB::Util.url_encode( RepositoryTestHelper::AWKWARD ) }", "/code/sample/blame/main/src/main.c", "/code/sample/commits", "/code/sample/commits/main/src/main.c", "/code/sample/branches",
      "/code/sample/tags", "/code/sample/contributors", "/code/sample/search", "/code/sample/search?q=farewell", "/code/sample/search?q=nowhere", *repository.commits( sha ).first.map { |commit| "/code/sample/commit/#{ commit.sha }" }
    ]
    with_cache do
      %w[ en fr de ja ].product( addresses ).each do |language, address|
        get address, headers: { "Accept-Language" => language }
        assert_response :success, "#{ address } #{ language }"
        assert_no_match( /%\{|translation missing/i, response.body, "#{ address } #{ language }" )
      end
    end
  end

  test "each link of these pages leads to a page" do
    create_repository
    seen, waiting = Set.new( [ "/code" ] ), [ "/code" ]
    with_cache do
      while ( address = waiting.shift )
        get address
        assert_response :success, address
        next unless response.media_type == "text/html"

        css_select( "main a[href^='/code'], main img[src^='/code']" ).each do |link|
          found = ( link[ "href" ] || link[ "src" ] ).split( "#" ).first
          # a file is looked at once, whichever the commit
          waiting << found if seen.add?( found.include?( "/commit/" ) ? found : found.sub( /\h{40}/, "commit" ) )
        end
      end
    end
    assert_operator seen.size, :>, 60
  end

  test "what isn't there is a 404, whatever is asked" do
    create_repository
    [
      "/code/nothing", "/code/..", "/code/sample/tree/nothing", "/code/sample/blob/main/nothing", "/code/sample/blob/main/%2e%2e/%2e%2e/HEAD", "/code/sample/raw/main/.git/config", "/code/sample/commit/HEAD", "/code/sample/commit/--all",
      "/code/sample/commit/#{ sha_lost }", "/code/sample/tree/#{ sha_lost }", "/code/sample/blame/main/picture.png", "/code/sample/blame/main/src", "/code/sample/archive/main.rar", "/code/sample/archive/nothing.zip", "/code/sample/archive/main/src.zip",
      "/code/sample/commits/main/nothing", "/code/sample/commits/main?page=9"
    ].each do |address|
      get address
      assert_response :not_found, address
    end
  end

  test "a folder asked for as a file is shown as a folder, and a file asked for as a folder as a file" do
    create_repository

    get "/code/sample/blob/main/src"
    assert_redirected_to "/code/sample/tree/main/src"
    get "/code/sample/tree/main/src/main.c"
    assert_redirected_to "/code/sample/blob/main/src/main.c"
  end

  test "a file itself is given as nothing that could act in a page" do
    create_repository

    get "/code/sample/raw/main/README.md"
    assert_equal "text/plain; charset=utf-8", response.headers[ "Content-Type" ]
    assert_includes response.body, "<script>alert( 1 )</script>"
    assert_equal "default-src 'none'; style-src 'unsafe-inline'; sandbox", response.headers[ "Content-Security-Policy" ]
    assert_equal "nosniff", response.headers[ "X-Content-Type-Options" ]

    get "/code/sample/raw/main/picture.png"
    assert_equal "image/png", response.media_type
    assert_match( /\Ainline/, response.headers[ "Content-Disposition" ] )
  end

  test "the code of a file is colored and escaped, each line having its number and its address" do
    create_repository
    get "/code/sample/blob/main/src/main.c"

    assert_select ".code_lines .line", 7
    assert_select "#L5 a[href='#L5'][data-line='5']", 1
    assert_select "#L5", /hello & <farewell>/
    assert_select "#L5 .pl-s", 1
  end

  test "a text reads as a text, its code one step away" do
    create_repository

    get "/code/sample/blob/main/README.md"
    assert_select ".formatted h2, .formatted h1", text: "Sample"
    assert_select ".formatted script, .formatted a[href^='javascript']", 0
    get "/code/sample/blob/main/README.md?plain=1"
    assert_select ".formatted", 0
    assert_select ".code_lines .line", 7
  end

  test "all of it can be taken home, as it was at a branch" do
    create_repository

    get "/code/sample/archive/main.zip"
    assert_equal "application/zip", response.media_type
    assert_match( /filename="sample-main\.zip"/, response.headers[ "Content-Disposition" ] )
    get "/code/sample/archive/other/branch.tar.gz"
    assert_equal "application/gzip", response.media_type
    assert_match( /filename="sample-other-branch\.tar\.gz"/, response.headers[ "Content-Disposition" ] )
  end

  test "each piece of the pages can be taken away by itself" do
    create_repository.path.join( "description" ).write( "a sample" )
    pieces = {
      "description" => [ "/code/sample", ".repository_description" ], "activity" => [ "/code", ".activity" ], "languages" => [ "/code/sample", "#languages_bar" ], "license" => [ "/code/sample", "#place > a[href$='LICENSE']" ],
      "clone" => [ "/code/sample", "#clone" ], "archives" => [ "/code/sample", "#archives" ], "history" => [ "/code/sample", "#repository_pages a[href='/code/sample/commits']" ], "branches" => [ "/code/sample", "#repository_pages a[href='/code/sample/branches']" ],
      "tags" => [ "/code/sample", "#repository_pages a[href='/code/sample/tags']" ], "contributors" => [ "/code/sample", "#repository_pages a[href='/code/sample/contributors']" ], "search" => [ "/code/sample", "#repository_search" ],
      "last_commit" => [ "/code/sample", ".commit_last" ], "ages" => [ "/code/sample", "#tree time" ], "messages" => [ "/code/sample", "#tree .entry_message a" ], "blame" => [ "/code/sample/blob/main/src/main.c", "a[href^='/code/sample/blame']" ],
      "raw" => [ "/code/sample/blob/main/src/main.c", "a[href^='/code/sample/raw']" ], "github" => [ "/code/sample", "#repository_pages a[href^='https://github.com']" ]
    }
    assert_equal Setting::CODE_PIECES.sort, pieces.keys.sort
    pieces.each do |piece, ( address, selector )|
      Setting.current.update!( code_pieces_hidden: [] )
      get address
      assert_select selector, { minimum: 1 }, piece
      Setting.current.update!( code_pieces_hidden: [ piece ] )
      get address
      assert_response :success, piece
      assert_select selector, { count: 0 }, piece
    end
  end

  test "the switch for colorblind visitors is there, and works out its colors in the browser when that is chosen" do
    create_repository

    get code_path
    assert_select "#second_toggle.colorblind[data-controller='second-switch hint']", 1
    Setting.current.update!( choices: { code_colorblind: "live" } )
    get code_path
    assert_select "#second_toggle.colorblind.live[data-controller='second-switch hint color-blindness']", 1
  end

  test "the characters fall faintly, strongly or not at all" do
    create_repository

    get code_path
    assert_select "#rain.faint", 1
    Setting.current.update!( choices: { code_rain: "strong" } )
    get code_path
    assert_select "#rain.strong", 1
    Setting.current.update!( choices: { code_rain: "none" } )
    get code_path
    assert_select "#rain", 0
  end
end

#	repositories_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
