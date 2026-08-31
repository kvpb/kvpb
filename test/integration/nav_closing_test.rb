require "test_helper"

# Whether the navigation's drawer closes by itself, once its header has left the window, or only by hand, with Escape: as the part of the site the page is in is set
class NavClosingTest < ActionDispatch::IntegrationTest
  def assert_closes_by_itself( value )
    assert_select "body[data-controller~='nav-drawer'][data-nav-drawer-closes-itself-value='#{ value }']", count: 1
  end

  test "on the front of the site, the part about Karl, the drawer is closed by hand only, and in every other part that has one it closes by itself" do
    sign_in_as( users( :one ) )
    album = Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )

    get root_path
    assert_response :success
    assert_closes_by_itself false

    # [ see_path, album_path( album ), read_path, listen_path, watch_path, code_path, map_path ].each do |path| — the gallery's pages having no drawer to close since the evening of 2026-12-21
    # [ read_path, listen_path, watch_path, code_path, map_path ].each do |path|
    #   get path
    #   assert_response :success, path
    #   assert_closes_by_itself true
    # end
    #
    # [ see_path, album_path( album ) ].each do |path|
    #   get path
    #   assert_response :success, path
    #   assert_select "body[data-controller~='nav-drawer']", count: 0
    # end
    # [ see_path, album_path( album ), read_path, listen_path, watch_path, code_path, map_path ].each do |path| — the map's navigation staying, since the evening of 2026-12-25
    [ see_path, album_path( album ), read_path, listen_path, watch_path, code_path ].each do |path|
      get path
      assert_response :success, path
      assert_closes_by_itself true
    end
  end

  test "once the back end has set it so, the drawer closes by itself on the front of the site, and no longer in the gallery" do
    sign_in_as( users( :one ) )
    Album.create!( title: "Kyoto in autumn", published_at: 1.day.ago )
    Setting.current.update!( nav_closes_itself_in: [ "about", "journal" ] )

    get root_path
    assert_closes_by_itself true

    get read_path
    assert_closes_by_itself true

    # get see_path — the gallery, having no drawer, closes none by itself, whatever the back end sets (until the night of 2026-12-21, when its layer was given the drawer's controller again)
    # get listen_path
    # assert_closes_by_itself false
    get see_path
    assert_closes_by_itself false
  end
end

#	nav_closing_test.rb
#	kvpb.fr
