require "test_helper"

class PhotosControllerTest < ActionDispatch::IntegrationTest
  test "edit requires a signed-in admin" do
    photo = create_photo!

    get edit_photo_path( photo.album, photo )
    assert_redirected_to root_path

    sign_in_as( users( :two ) )
    get edit_photo_path( photo.album, photo )
    assert_redirected_to root_path
  end

  test "update overrides a field and stops it from being overwritten by the next refresh" do
    sign_in_as( users( :one ) )
    photo = create_photo!

    patch photo_path( photo.album, photo ), params: { photo: { author: "Someone Else" } }

    photo.reload
    assert_equal "Someone Else", photo.author
    assert photo.author_overridden?
  end

  test "update recomputes the album's own captured period" do
    sign_in_as( users( :one ) )
    photo = create_photo!( "sample_full_exif.jpg" )
    photo.refresh_from_exif!

    patch photo_path( photo.album, photo ), params: { photo: { author: "Someone Else" } }

    assert_equal Date.new( 2024, 5, 10 ), photo.album.reload.taken_from
  end

  test "destroy removes the photo and requires a signed-in admin" do
    photo = create_photo!

    assert_no_difference( "Photo.count" ) do
      delete photo_path( photo.album, photo )
    end

    sign_in_as( users( :one ) )
    assert_difference( "Photo.count", -1 ) do
      delete photo_path( photo.album, photo )
    end
  end

  test "the form for a photograph offers its being a featured work" do
    sign_in_as( users( :one ) )
    photo = create_photo!

    get edit_photo_path( photo.album, photo )

    assert_select "input[type=checkbox][name='photo[featured]']"
  end

  test "update lets an admin make a photograph a featured work, and take it off the featured works again" do
    sign_in_as( users( :one ) )
    photo = create_photo!

    patch photo_path( photo.album, photo ), params: { photo: { featured: "1" } }
    assert photo.reload.featured?

    patch photo_path( photo.album, photo ), params: { photo: { featured: "0" } }
    assert_not photo.reload.featured?
  end

  test "update leaves a photograph a featured work when the form says nothing of it" do
    sign_in_as( users( :one ) )
    photo = create_photo!
    photo.update!( featured: true )

    patch photo_path( photo.album, photo ), params: { photo: { author: "Someone Else" } }

    assert photo.reload.featured?
  end

  test "a guest can't make a photograph a featured work" do
    photo = create_photo!

    patch photo_path( photo.album, photo ), params: { photo: { featured: "1" } }

    assert_not photo.reload.featured?
  end

  test "destroy takes the album with its last photograph, nothing of it remaining" do
    sign_in_as( users( :one ) )
    photo = create_photo!
    album = photo.album

    assert_difference( [ "Photo.count", "Album.count" ], -1 ) do
      delete photo_path( album, photo )
    end

    assert_redirected_to see_path
    assert_not Album.exists?( album.id )
  end

  test "destroy leaves the album when other photographs remain in it" do
    sign_in_as( users( :one ) )
    photo = create_photo!
    album = photo.album
    album.photos.create!( position: 2 )

    assert_difference( "Photo.count", -1 ) do
      assert_no_difference( "Album.count" ) do
        delete photo_path( album, photo )
      end
    end

    assert_redirected_to album_path( album )
  end

  test "destroy leaves an album whose last photograph it takes while something else is left in it, a passage or a description" do
    sign_in_as( users( :one ) )
    photo = create_photo!
    photo.album.passages.create!( heading: "A chapter", position: 1 )

    assert_no_difference( "Album.count" ) { delete photo_path( photo.album, photo ) }
    assert_redirected_to album_path( photo.album )

    other = create_photo!
    other.album.update!( description: "A few words" )

    assert_no_difference( "Album.count" ) { delete photo_path( other.album, other ) }
  end

  test "the form for a photograph says so when deleting it would leave nothing of its album" do
    sign_in_as( users( :one ) )
    only = create_photo!

    get edit_photo_path( only.album, only )
    assert_select "button[data-turbo-confirm*='goes with it']"

    second = only.album.photos.create!( position: 2 )

    get edit_photo_path( only.album, second )
    assert_select "button[data-turbo-confirm='Delete this photo?']"
  end

  test "the form for a photograph offers its place on the podium of its album" do
    sign_in_as( users( :one ) )
    photo = create_photo!

    get edit_photo_path( photo.album, photo )

    assert_select "select[name='photo[podium_place]'] option", count: 6
  end

  test "update puts a photograph where the admin chose on the podium, taking the place from the one that had it, and blank hands it back to the automatic order" do
    sign_in_as( users( :one ) )
    photo = create_photo!
    other = photo.album.photos.create!( position: 2, podium_place: 1 )

    patch photo_path( photo.album, photo ), params: { photo: { podium_place: "1" } }

    assert_equal 1, photo.reload.podium_place
    assert_nil other.reload.podium_place

    patch photo_path( photo.album, photo ), params: { photo: { podium_place: "" } }

    assert_nil photo.reload.podium_place
  end

  test "update leaves the place on the podium alone when the form says nothing of it" do
    sign_in_as( users( :one ) )
    photo = create_photo!
    photo.update!( podium_place: 2 )

    patch photo_path( photo.album, photo ), params: { photo: { author: "Someone Else" } }

    assert_equal 2, photo.reload.podium_place
  end

  test "a guest can't put a photograph on the podium" do
    photo = create_photo!

    patch photo_path( photo.album, photo ), params: { photo: { podium_place: "1" } }

    assert_nil photo.reload.podium_place
  end

  test "the form for a photograph offers its own title" do
    sign_in_as( users( :one ) )
    photo = create_photo!

    get edit_photo_path( photo.album, photo )

    assert_select "input[name='photo[title]']"
  end

  test "update gives a photograph a title, and blank takes it away" do
    sign_in_as( users( :one ) )
    photo = create_photo!

    patch photo_path( photo.album, photo ), params: { photo: { title: "  Hold my camera " } }

    assert_equal "Hold my camera", photo.reload.title

    patch photo_path( photo.album, photo ), params: { photo: { title: "" } }

    assert_nil photo.reload.title
  end

  test "update leaves the title alone when the form says nothing of it" do
    sign_in_as( users( :one ) )
    photo = create_photo!
    photo.update!( title: "Hold my camera" )

    patch photo_path( photo.album, photo ), params: { photo: { author: "Someone Else" } }

    assert_equal "Hold my camera", photo.reload.title
  end

  test "a guest can't title a photograph" do
    photo = create_photo!

    patch photo_path( photo.album, photo ), params: { photo: { title: "Hold my camera" } }

    assert_nil photo.reload.title
  end

  private
    def create_photo!( fixture_filename = "sample.jpg" )
      album = Album.create!( title: "Test Album" )
      photo = album.photos.create!( position: 1 )
      photo.image.attach( io: File.open( file_fixture( fixture_filename ) ), filename: fixture_filename, content_type: "image/jpeg" )
      photo
    end
end

#	photos_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
