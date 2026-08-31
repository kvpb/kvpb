require "test_helper"

class ArticlesControllerTest < ActionDispatch::IntegrationTest
  include WordTestHelper

  test "index lists only published articles for guests" do
    get read_path

    assert_response :success
    assert_match articles( :published ).headline, response.body
    assert_no_match articles( :draft ).headline, response.body
  end

  # test "index lists drafts too for a signed-in admin" do
  #   sign_in_as( users( :one ) )
  #
  #   get read_path
  #
  #   assert_match articles( :draft ).headline, response.body
  # end
  test "the journal is the same for a signed-in admin as for anyone: what isn't published is in the back end" do
    sign_in_as( users( :one ) )

    get read_path

    assert_match articles( :published ).headline, response.body
    assert_no_match articles( :draft ).headline, response.body
  end

  # test "index gives the splash to the article ranked by hand, not the most recent one" do
  #   Article.destroy_all
  #   Article.create!( headline: "Most recent", body: "Body", published_at: 1.hour.ago )
  #   Article.create!( headline: "Placed by hand", body: "Body", published_at: 1.year.ago, front_page_rank: 1 )
  #
  #   get read_path
  #
  #   assert_response :success
  #   assert_operator response.body.index( "Placed by hand" ), :<, response.body.index( "Most recent" )
  # end
  test "index gives the first place to the latest article, or to the one ranked by hand when that is chosen" do
    Article.destroy_all
    publish( "2026-08-02 the latest.md" )
    publish( "2025-08-02 placed by hand.md" ).article.update!( front_page_rank: 1 )

    get read_path
    assert_operator response.body.index( "the latest" ), :<, response.body.index( "placed by hand" )

    Setting.current.update!( choices: { journal_order: "hand" } )
    get read_path
    assert_operator response.body.index( "placed by hand" ), :<, response.body.index( "the latest" )
  end

  test "index carries a dateline" do
    get read_path

    # assert_match "Late Edition", response.body
    assert_match "late edition", response.body
  end

  test "index redirects guests to root when the journal is empty" do
    Article.published.destroy_all

    get read_path

    assert_redirected_to root_path
  end

  test "index still renders for a signed-in admin when the journal is empty" do
    Article.published.destroy_all
    sign_in_as( users( :one ) )

    get read_path

    assert_response :success
  end

  test "show renders a published article for guests" do
    get article_path( articles( :published ) )

    assert_response :success
  end

  test "show 404s a draft for guests" do
    get article_path( articles( :draft ) )

    assert_response :not_found
  end

  test "show renders a draft for a signed-in admin" do
    sign_in_as( users( :one ) )

    get article_path( articles( :draft ) )

    assert_response :success
  end

  # until 2026-12-25, when the journal took to being filled with files: nothing is written in it any more, see EditionsControllerTest
  # test "new requires a signed-in admin" do
  #   get new_article_path
  #   assert_redirected_to root_path
  #
  #   sign_in_as( users( :two ) )
  #   get new_article_path
  #   assert_redirected_to root_path
  # end

  # test "create requires a signed-in admin" do
  #   assert_no_difference( "Article.count" ) do
  #     post backend_journal_path, params: { article: { headline: "Hello", body: "Body" } }
  #   end
  # end

  # test "create builds an article as a draft by default" do
  #   sign_in_as( users( :one ) )
  #
  #   assert_difference( "Article.count", 1 ) do
  #     post backend_journal_path, params: { article: { headline: "Hello World", body: "Body" } }
  #   end
  #
  #   assert_not Article.find_by!( identifier: "hello-world" ).published?
  # end

  test "update lets an admin publish and lock comments" do
    sign_in_as( users( :one ) )
    article = articles( :draft )

    patch backend_article_path( article ), params: { article: { published_at: Time.current, comments_locked: true } }

    article.reload
    assert article.published?
    assert article.comments_locked?
  end

  test "destroy requires a signed-in admin" do
    assert_no_difference( "Article.count" ) do
      delete backend_article_path( articles( :published ) )
    end
  end

  # test "autosave create responds with json and switches the record to update mode" do
  #   sign_in_as( users( :one ) )
  #
  #   assert_difference( "Article.count", 1 ) do
  #     post backend_journal_path( format: :json ), params: { article: { headline: "Autosaved draft" } }
  #   end
  #
  #   assert_response :success
  #   body = JSON.parse( response.body )
  #   article = Article.find_by!( identifier: "autosaved-draft" )
  #   assert body[ "ok" ]
  #   assert_equal edit_article_path( article ), body[ "edit_url" ]
  #   assert_not article.published?
  # end

  # test "autosave create with a blank headline reports errors instead of creating a row" do
  #   sign_in_as( users( :one ) )
  #
  #   assert_no_difference( "Article.count" ) do
  #     post backend_journal_path( format: :json ), params: { article: { headline: "" } }
  #   end
  #
  #   assert_response :unprocessable_entity
  #   assert_not JSON.parse( response.body )[ "ok" ]
  # end

  test "autosave update responds with json" do
    sign_in_as( users( :one ) )
    article = articles( :draft )

    patch backend_article_path( article, format: :json ), params: { article: { lede: "Updated via autosave" } }

    assert_response :success
    assert JSON.parse( response.body )[ "ok" ]
    assert_equal "Updated via autosave", article.reload.lede
  end

  test "an article is served in the visitor's language, and failing that in English, French or German" do
    publish( "zion.fr.md", "# Le canyon\n\nDu grès." )
    publish( "zion.de.md", "# Die Schlucht\n\nSandstein." )

    get article_path( "zion" ), headers: { "Accept-Language" => "de" }
    assert_select "article[lang='de']"
    assert_match "Sandstein.", response.body

    get article_path( "zion" ), headers: { "Accept-Language" => "ja" }
    assert_match "Du grès.", response.body

    publish( "zion.en.md", "# The canyon\n\nSandstone." )

    get article_path( "zion" ), headers: { "Accept-Language" => "ja" }
    assert_match "Sandstone.", response.body
  end

  test "a file that isn't published is looked at by an admin alone" do
    publish( "zion.md", "# Zion\n\nPublished." )
    waiting = Edition.receive( "zion.md", "# Zion\n\nWaiting." )

    get article_path( "zion", edition: waiting.id )
    assert_match "Published.", response.body
    assert_no_match "Waiting.", response.body

    sign_in_as( users( :one ) )
    get article_path( "zion", edition: waiting.id )
    assert_match "Waiting.", response.body
  end

  test "an article all of whose files are gone has no page" do
    articles( :published ).editions.delete_all

    get article_path( articles( :published ) )

    assert_response :not_found
  end

  test "older articles are ten by ten, or by year when that is chosen" do
    Article.destroy_all
    12.times { |i| publish( "#{ i < 11 ? 2026 : 2025 }-08-#{ 10 + i } story #{ i }.md" ) }

    get read_path
    assert_select ".story", count: 10

    get read_path( page: 2 )
    assert_select ".story", count: 2

    Setting.current.update!( choices: { journal_older: "years" } )

    get read_path( year: 2025 )
    assert_select ".story", count: 1
    assert_match "story 11", response.body

    get read_path( year: "1995" )
    assert_select ".story", count: 10
  end

  test "every paper there is to choose from is printed, and only an admin may look at one that isn't chosen" do
    publish( "zion.md", "# Zion\n\n![A canyon](canyon.jpg)\n\n#{ "Sandstone, water and patience. " * 200 }" )
    sign_in_as( users( :one ) )

    Setting::CHOICES.slice( :journal_format, :journal_width, :journal_text, :journal_older, :journal_bar, :journal_news ).each do |name, values|
      values.each do |value|
        get read_path( name => value )
        assert_response :success, "#{ name }: #{ value }"
        assert_select ".story", { minimum: 3 }, "#{ name }: #{ value }"
      end
    end
    get read_path( journal_format: "modern" )
    assert_select ".set_modules"

    reset!
    get read_path( journal_format: "modern" )
    assert_select ".set_modules", count: 0
  end

  test "the style of a Word file is on its article's own page alone" do
    publish( "zion.docx", word_file( word_paragraph( "Set by hand.", run: '<w:color w:val="C00000"/>' ) ) )

    get article_path( "zion" )
    assert_select "style", text: /#article_text/

    get read_path
    assert_select "style", text: /#article_text/, count: 0
  end

  test "an article's page and the journal's years are of the day it was written on, where it was" do
    Time.use_zone( "Europe/Paris" ) { publish( "2026-01-01 zion.md" ) }
    publish( "2024-01-01 bryce.md" )
    Setting.current.update!( choices: { journal_older: "years" } )

    get article_path( "zion" )
    assert_select "time[datetime='2026-01-01']", text: "January 1, 2026"

    get read_path( year: "2026" )
    assert_select "nav.pagination", text: /2026\s*2024/
    assert_select ".story h2", text: "zion", count: 1
    assert_select ".story h2", text: "bryce", count: 0
  end

  test "an article with no title says so, and gives the page its date" do
    publish( "2026-08-05.md", "Nothing above." )

    get article_path( "no-title" )

    assert_select ".untitled", text: "no title"
  end

  private
    def publish( name, text = "Text of #{ name }." )
      Edition.receive( name, text ).tap( &:publish )
    end
end

#	articles_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
