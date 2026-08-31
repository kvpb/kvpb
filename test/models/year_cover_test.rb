require "test_helper"

class YearCoverTest < ActiveSupport::TestCase
  test "a year is shown by a photograph taken in that year" do
    photo = photo_in( 2024 )

    assert YearCover.new( year: 2024, photo: photo ).valid?
    cover = YearCover.new( year: 2023, photo: photo )
    assert_not cover.valid?
    assert_includes cover.errors[ :photo ], "must be one of that year's own photographs"
  end

  test "the albums with no date have a cover of their own, the one whose year is nothing" do
    timeless = photo_in( nil )

    assert YearCover.new( year: nil, photo: timeless ).valid?
    assert_not YearCover.new( year: 2024, photo: timeless ).valid?
  end

  test "a year has one cover only" do
    YearCover.create!( year: 2024, photo: photo_in( 2024 ) )

    assert_not YearCover.new( year: 2024, photo: photo_in( 2024 ) ).valid?
  end

  test "so do the albums with no date" do
    YearCover.create!( year: nil, photo: photo_in( nil ) )

    assert_not YearCover.new( year: nil, photo: photo_in( nil ) ).valid?
  end

  test "of finds the cover of a page, whether a year or no date at all" do
    dated = YearCover.create!( year: 2024, photo: photo_in( 2024 ) )
    timeless = YearCover.create!( year: nil, photo: photo_in( nil ) )

    assert_equal dated, YearCover.of( 2024 )
    assert_equal timeless, YearCover.of( YearMap::SOMETIME )
    assert_nil YearCover.of( 2023 )
  end

  test "photo_ids gives each cover's photograph by the year it stands for, those with no date as YearMap::SOMETIME" do
    dated = photo_in( 2024 )
    timeless = photo_in( nil )
    YearCover.create!( year: 2024, photo: dated )
    YearCover.create!( year: nil, photo: timeless )

    assert_equal( { 2024 => dated.id, YearMap::SOMETIME => timeless.id }, YearCover.photo_ids )
  end

  test "the featured works have a cover of their own, one of a featured work's photographs, kept under the year 0 there never was" do
    featured = photo_in( 2024, featured: true )
    plain = photo_in( 2024 )

    assert YearCover.new( year: YearCover::FEATURED, photo: featured ).valid?
    cover = YearCover.new( year: YearCover::FEATURED, photo: plain )
    assert_not cover.valid?
    assert_includes cover.errors[ :photo ], "must be one of the featured works' own photographs"
  end

  test "a featured work's photograph is a picture of its year too, a featured work being shown on the page of its year as well" do
    assert YearCover.new( year: 2024, photo: photo_in( 2024, featured: true ) ).valid?
  end

  test "the featured works' cover is found as :featured, and is that page's in photo_ids" do
    featured = photo_in( 2024, featured: true )
    cover = YearCover.create!( year: YearCover::FEATURED, photo: featured )

    assert_equal cover, YearCover.of( :featured )
    assert_equal :featured, cover.page
    assert_equal( { featured: featured.id }, YearCover.photo_ids )
  end

  test "deleting the photograph takes its cover with it" do
    photo = photo_in( 2024 )
    YearCover.create!( year: 2024, photo: photo )

    assert_difference( "YearCover.count", -1 ) { photo.destroy }
  end

  private
    def photo_in( year, featured: false )
      album = Album.create!( title: "Album #{ Album.count }", taken_until: year && Date.new( year, 6, 15 ) )
      album.photos.create!( position: 1, featured: featured )
    end
end

#	year_cover_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
