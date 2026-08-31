require "test_helper"

class YearCoversControllerTest < ActionDispatch::IntegrationTest
  test "choosing a year's picture requires a signed-in admin" do
    photo = photo_in( 2024 )

    assert_no_difference( "YearCover.count" ) do
      patch year_cover_path( year: 2024 ), params: { photo_id: photo.id }
    end
    assert_redirected_to root_path

    sign_in_as( users( :two ) )
    assert_no_difference( "YearCover.count" ) do
      patch year_cover_path( year: 2024 ), params: { photo_id: photo.id }
    end
    assert_redirected_to root_path
  end

  test "an admin makes a photograph the picture of its year" do
    sign_in_as( users( :one ) )
    photo = photo_in( 2024 )

    patch year_cover_path( year: 2024 ), params: { photo_id: photo.id }

    assert_equal photo, YearCover.of( 2024 ).photo
    assert_redirected_to see_path( year: 2024 )
  end

  test "choosing again replaces the choice, it doesn't add to it" do
    sign_in_as( users( :one ) )
    first = photo_in( 2024 )
    second = photo_in( 2024 )

    patch year_cover_path( year: 2024 ), params: { photo_id: first.id }
    patch year_cover_path( year: 2024 ), params: { photo_id: second.id }

    assert_equal 1, YearCover.where( year: 2024 ).count
    assert_equal second, YearCover.of( 2024 ).photo
  end

  test "the albums with no date can be given a picture too" do
    sign_in_as( users( :one ) )
    photo = photo_in( nil )

    patch year_cover_path( year: "OUTATIME" ), params: { photo_id: photo.id }

    assert_equal photo, YearCover.of( YearMap::SOMETIME ).photo
    assert_redirected_to see_path( year: "OUTATIME" )
  end

  test "a photograph of another year is refused, and the admin is told why" do
    sign_in_as( users( :one ) )
    photo = photo_in( 2024 )

    assert_no_difference( "YearCover.count" ) do
      patch year_cover_path( year: 2023 ), params: { photo_id: photo.id }
    end

    assert_equal "Photo must be one of that year's own photographs", flash[ :alert ]
  end

  test "the featured works can be given a picture too" do
    sign_in_as( users( :one ) )
    photo = photo_in( 2024, featured: true )

    patch year_cover_path( year: "featured" ), params: { photo_id: photo.id }

    assert_equal photo, YearCover.of( :featured ).photo
    assert_redirected_to see_path
  end

  test "a photograph that is no featured work's is refused for the featured works, and the admin is told why" do
    sign_in_as( users( :one ) )
    photo = photo_in( 2024 )

    assert_no_difference( "YearCover.count" ) do
      patch year_cover_path( year: "featured" ), params: { photo_id: photo.id }
    end

    assert_equal "Photo must be one of the featured works' own photographs", flash[ :alert ]
  end

  test "an admin puts the featured works back to the picture visitors have looked at longest" do
    sign_in_as( users( :one ) )
    YearCover.create!( year: YearCover::FEATURED, photo: photo_in( 2024, featured: true ) )

    delete year_cover_path( year: "featured" )

    assert_nil YearCover.of( :featured )
    assert_redirected_to see_path
  end

  test "a year that is no page at all, and a photograph that doesn't exist, are not found" do
    sign_in_as( users( :one ) )
    photo = photo_in( 2024 )

    [ "nonsense", "0", "-5" ].each do |year|
      patch year_cover_path( year: year ), params: { photo_id: photo.id }
      assert_response :not_found, "year #{ year.inspect }"
    end
    patch year_cover_path( year: 2024 ), params: { photo_id: 0 }
    assert_response :not_found
  end

  test "an admin puts a year back to the picture visitors have looked at longest" do
    sign_in_as( users( :one ) )
    YearCover.create!( year: 2024, photo: photo_in( 2024 ) )

    delete year_cover_path( year: 2024 )

    assert_nil YearCover.of( 2024 )
    assert_redirected_to see_path( year: 2024 )
  end

  test "putting a year back requires a signed-in admin" do
    YearCover.create!( year: 2024, photo: photo_in( 2024 ) )

    assert_no_difference( "YearCover.count" ) do
      delete year_cover_path( year: 2024 )
    end
  end

  private
    def photo_in( year, featured: false )
      album = Album.create!( title: "Album #{ Album.count }", taken_until: year && Date.new( year, 6, 15 ) )
      album.photos.create!( position: 1, featured: featured )
    end
end

#	year_covers_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
