require "test_helper"

# Where the word mark leads: the front of the site, or, in a part the back end has set so, the front of that part
class WordmarkTest < ActionDispatch::IntegrationTest
  def assert_wordmark_leads_to( path )
    assert_select "a[href='#{ path }'] > #wordmark", count: 1
  end

  test "in the gallery too the word mark leads to the front of the site, to begin with — its flag was un-set, 2026-12-21 — whichever page of it a guest is on" do
    album = Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )

    get see_path
    assert_response :success
    assert_wordmark_leads_to root_path

    get album_path( album )
    assert_response :success
    assert_wordmark_leads_to root_path
  end

  # the test as it was, before the gallery's flag was un-set: it is the gallery's once the back end sets it
  test "in the gallery, once the back end sets it, the word mark leads back to the gallery itself, whichever page of it a guest is on" do
    Setting.current.update!( wordmark_stays_in: [ "gallery" ] )
    album = Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )

    get see_path
    assert_response :success
    assert_wordmark_leads_to see_path

    get album_path( album )
    assert_response :success
    assert_wordmark_leads_to see_path
  end

  test "on the front of the site the word mark leads to the front of the site" do
    get root_path

    assert_response :success
    assert_wordmark_leads_to root_path
  end

  test "in the journal the word mark leads to the front of the site until the back end sets the journal too, and the gallery is then no longer set" do
    get read_path
    assert_response :success
    assert_wordmark_leads_to root_path

    Setting.current.update!( wordmark_stays_in: [ "journal" ] )
    get read_path
    assert_wordmark_leads_to read_path

    Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )
    get see_path
    assert_wordmark_leads_to root_path
  end

  test "in every part of the site that can be set, the word mark leads to the part itself once it is set so, and to the front of the site before" do
    sign_in_as( users( :one ) )
    Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )

    { "journal" => read_path, "gallery" => see_path, "records" => listen_path, "videos" => watch_path, "code" => code_path, "map" => map_path }.each do |part, front|
      Setting.current.update!( wordmark_stays_in: [] )
      get front
      assert_response :success, part
      assert_wordmark_leads_to root_path

      Setting.current.update!( wordmark_stays_in: [ part ] )
      get front
      assert_wordmark_leads_to front
    end
  end
end

#	wordmark_test.rb
#	kvpb.fr
