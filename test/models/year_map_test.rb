require "test_helper"

class YearMapTest < ActiveSupport::TestCase
  test "its years are the ones something was photographed in, the newest first, and those with no date after the oldest" do
    album_in( 2023 )
    album_in( 2025 )
    album_in( 2023, title: "Another" )
    album_in( nil, title: "No date" )

    assert_equal [ 2025, 2023, YearMap::SOMETIME ], YearMap.new( Album.published ).years
  end

  test "an empty gallery has no years and no squares" do
    map = YearMap.new( Album.published )

    assert_equal [], map.years
    assert_equal [], map.entries
  end

  test "drafts are left out of it for a visitor, and kept in it for the albums an admin is given" do
    album_in( 2022, published: false )
    album_in( 2021 )

    assert_equal [ 2021 ], YearMap.new( Album.published ).years
    assert_equal [ 2022, 2021 ], YearMap.new( Album.all ).years
  end

  test "a year is shown by the photograph visitors have looked at longest that year" do
    album = album_in( 2024 )
    quiet = photo_in( album, position: 1, dwell: 5 )
    famous = photo_in( album, position: 2, dwell: 90 )
    other = album_in( 2024, title: "Other" )
    photo_in( other, position: 1, dwell: 60 )

    entry = YearMap.new( Album.published ).entries.find( &:year_tile? )

    assert_equal famous, entry.photo
    assert_not_equal quiet, entry.photo
  end

  test "until visitors have looked at anything, a year is shown by the photograph its own page shows first" do
    older = album_in( 2024, date: Date.new( 2024, 2, 1 ) )
    photo_in( older, position: 1 )
    newer = album_in( 2024, date: Date.new( 2024, 9, 1 ), title: "Newer" )
    first = photo_in( newer, position: 1 )
    photo_in( newer, position: 2 )

    assert_equal first, YearMap.new( Album.published ).entries.find( &:year_tile? ).photo
  end

  test "what Karl lists by hand sits among the years by its own date, newest first, a year's own square before it" do
    album_in( 2025 )
    album_in( 2024, title: "February", date: Date.new( 2024, 2, 1 ) )
    july = album_in( 2024, title: "Brittany", date: Date.new( 2024, 7, 9 ), listed: true )
    september = album_in( 2024, title: "Road trip", date: Date.new( 2024, 9, 10 ), listed: true )

    entries = YearMap.new( Album.published ).entries

    assert_equal [ [ 2025, nil ], [ 2024, nil ], [ 2024, september ], [ 2024, july ] ], entries.map { |entry| [ entry.year, entry.album ] }
  end

  test "an album that is not listed has no square of its own, only its year does" do
    album_in( 2024, title: "Unlisted" )

    assert_equal 1, YearMap.new( Album.published ).entries.size
  end

  test "a listed square is called by the title it was given, else the album's, else by nothing, its dates alone saying what it is" do
    given = album_in( 2024, title: "Brittany", listed: true, map_title: "Summer in Brittany" )
    named = album_in( 2023, title: "Paris", listed: true )
    bare = album_in( 2022, title: nil, listed: true )

    titles = YearMap.new( Album.published ).entries.reject( &:year_tile? ).to_h { |entry| [ entry.album, entry.title ] }

    assert_equal "Summer in Brittany", titles[ given ]
    assert_equal "Paris", titles[ named ]
    assert_nil titles[ bare ]
  end

  test "a listed square carries the dates of its album" do
    album_in( 2024, title: "Brittany", date: Date.new( 2024, 7, 9 ), from: Date.new( 2024, 7, 1 ), listed: true )

    entry = YearMap.new( Album.published ).entries.reject( &:year_tile? ).first

    assert_equal "from July 1, 2024 to July 9, 2024", entry.date_label
  end

  test "a listed square is shown by the photograph picked for it, else by the album's own most looked at" do
    album = album_in( 2024, listed: true )
    plain = photo_in( album, position: 1, dwell: 40 )
    picked = photo_in( album, position: 2, dwell: 1 )
    album.update!( map_photo: picked )

    assert_equal picked, listed_entry_photo

    album.update!( map_photo: nil )

    assert_equal plain, listed_entry_photo
  end

  test "an album with no date, listed by hand, is placed after the oldest year" do
    album_in( 2024 )
    timeless = album_in( nil, title: "Whenever", listed: true )

    entries = YearMap.new( Album.published ).entries

    assert_equal [ 2024, YearMap::SOMETIME ], entries.map( &:year ).uniq
    assert_equal timeless, entries.last.album
  end

  test "a year's picture chosen by hand is the one it is shown by, whatever visitors have looked at longest" do
    album = album_in( 2024 )
    famous = photo_in( album, position: 1, dwell: 90 )
    chosen = photo_in( album, position: 2, dwell: 1 )
    YearCover.create!( year: 2024, photo: chosen )

    entry = YearMap.new( Album.published ).entries.find( &:year_tile? )

    assert_equal chosen, entry.photo
    assert_not_equal famous, entry.photo
  end

  test "the albums with no date are shown by a picture chosen by hand too" do
    album_in( 2024 )
    timeless = album_in( nil, title: "Whenever" )
    photo_in( timeless, position: 1, dwell: 50 )
    chosen = photo_in( timeless, position: 2 )
    YearCover.create!( year: nil, photo: chosen )

    entry = YearMap.new( Album.published ).entries.find { |candidate| candidate.year == YearMap::SOMETIME }

    assert_equal chosen, entry.photo
  end

  test "a chosen picture that has since gone to another year is forgotten, and the year goes back to the one most looked at" do
    moved = album_in( 2024, title: "Moved" )
    photo_in( moved, position: 1, dwell: 90 )
    chosen = photo_in( moved, position: 2, dwell: 1 )
    YearCover.create!( year: 2024, photo: chosen )
    stays = photo_in( album_in( 2024, title: "Stays" ), position: 1, dwell: 5 )
    moved.update!( taken_until: Date.new( 2023, 6, 15 ) )

    entries = YearMap.new( Album.published ).entries.select( &:year_tile? )

    assert_equal stays, entries.find { |entry| entry.year == 2024 }.photo
    assert_not_equal chosen, entries.find { |entry| entry.year == 2023 }.photo
  end

  test "a chosen picture still unpublished is not shown to a visitor, who is shown the one most looked at, and is to the admin" do
    shown = photo_in( album_in( 2024 ), position: 1, dwell: 5 )
    secret = photo_in( album_in( 2024, title: "Draft", published: false ), position: 1 )
    YearCover.create!( year: 2024, photo: secret )

    assert_equal shown, YearMap.new( Album.published ).entries.find( &:year_tile? ).photo
    assert_equal secret, YearMap.new( Album.all ).entries.find( &:year_tile? ).photo
  end

  test "the featured works are page zero ahead of every year, and there is none while nothing is featured" do
    album_in( 2025 )

    assert_not YearMap.new( Album.published ).featured?
    assert_equal [ 2025 ], YearMap.new( Album.published ).pages

    photo_in( album_in( 2023, title: "Beloved" ), position: 1, featured: true )
    album_in( 2023, title: "Plain" )
    map = YearMap.new( Album.published )

    assert map.featured?
    assert_equal [ :featured, 2025, 2023 ], map.pages
  end

  test "the featured works have a square of their own, first of all, only once it is asked for, and only if there are any" do
    album_in( 2025 )
    photo_in( album_in( 2023, title: "Beloved" ), position: 1, featured: true )

    assert_equal [ 2025, 2023 ], YearMap.new( Album.published ).entries.map( &:year )

    map = YearMap.new( Album.published, featured_tile: true )

    assert_equal [ :featured, 2025, 2023 ], map.entries.map( &:year )
    assert map.entries.first.year_tile?
    assert_equal [ 2025 ], YearMap.new( Album.published.where.not( title: "Beloved" ), featured_tile: true ).entries.map( &:year )
  end

  test "a featured work is on the page of its year as well, so a year with nothing but featured works has its square like any other" do
    album_in( 2024, title: "Kept" )
    photo_in( album_in( 2024, title: "Beloved" ), position: 1, featured: true )
    photo_in( album_in( 2019, title: "Only one" ), position: 1, featured: true )
    photo_in( album_in( nil, title: "Whenever" ), position: 1, featured: true )

    map = YearMap.new( Album.published )

    assert_equal [ 2024, 2019, YearMap::SOMETIME ], map.years
    assert_equal [ :featured, 2024, 2019, YearMap::SOMETIME ], map.pages
    assert_equal [ 2024, 2019, YearMap::SOMETIME ], map.entries.map( &:year )
  end

  test "the featured works are shown by the one visitors have looked at longest, and a year by the photograph looked at longest in it, a featured work's included" do
    plain = photo_in( album_in( 2024, title: "Plain" ), position: 1, dwell: 5 )
    famous = photo_in( album_in( 2024, title: "Famous" ), position: 1, dwell: 500, featured: true )
    quiet = photo_in( album_in( 2023, title: "Quiet" ), position: 1, dwell: 7, featured: true )

    entries = YearMap.new( Album.published, featured_tile: true ).entries

    assert_equal famous, entries.find { |entry| entry.year == :featured }.photo
    assert_equal famous, entries.find { |entry| entry.year == 2024 }.photo
    assert_equal quiet, entries.find { |entry| entry.year == 2023 }.photo
    assert_not_equal plain, entries.find { |entry| entry.year == 2024 }.photo
  end

  test "until visitors have looked at anything, the featured works are shown by the one their own page shows first, the most recent" do
    photo_in( album_in( 2020, title: "Older", date: Date.new( 2020, 3, 1 ) ), position: 1, featured: true )
    newer = photo_in( album_in( 2024, title: "Newer", date: Date.new( 2024, 8, 1 ) ), position: 1, featured: true )

    assert_equal newer, YearMap.new( Album.published, featured_tile: true ).entries.first.photo
  end

  test "the picture of the featured works chosen by hand is the one they are shown by, and is forgotten once it is no featured work's" do
    album = album_in( 2024, title: "Beloved" )
    photo_in( album, position: 1, dwell: 90, featured: true )
    chosen = photo_in( album, position: 2, dwell: 1, featured: true )
    YearCover.create!( year: YearCover::FEATURED, photo: chosen )

    assert_equal chosen, YearMap.new( Album.published, featured_tile: true ).entries.first.photo

    album.photos.update_all( featured: false )
    own = photo_in( album_in( 2022, title: "Other" ), position: 1, dwell: 3, featured: true )

    assert_equal own, YearMap.new( Album.published, featured_tile: true ).entries.first.photo
  end

  test "a year's picture chosen by hand stays its picture when it becomes a featured work, which only adds that picture to the featured works" do
    moved = album_in( 2024, title: "Moved" )
    chosen = photo_in( moved, position: 1, dwell: 1 )
    YearCover.create!( year: 2024, photo: chosen )
    photo_in( album_in( 2024, title: "Stays" ), position: 1, dwell: 5 )
    chosen.update!( featured: true )

    entries = YearMap.new( Album.published, featured_tile: true ).entries

    assert_equal chosen, entries.find { |entry| entry.year == 2024 }.photo
    assert_equal chosen, entries.find { |entry| entry.year == :featured }.photo
  end

  test "what Karl lists by hand stays a square of its own whether it is a featured work or not, placed among the years by its own date" do
    album_in( 2025 )
    trip = album_in( 2024, title: "Brittany", date: Date.new( 2024, 7, 9 ), listed: true )
    photo_in( trip, position: 1, featured: true )

    entries = YearMap.new( Album.published, featured_tile: true ).entries

    assert_equal [ [ :featured, nil ], [ 2025, nil ], [ 2024, nil ], [ 2024, trip ] ], entries.map { |entry| [ entry.year, entry.album ] }
  end

  test "the featured works are only the photographs marked, so they are shown by one of those and never by another of the same album" do
    album = album_in( 2024, title: "Mixed" )
    photo_in( album, position: 1, dwell: 900 )
    kept = photo_in( album, position: 2, dwell: 1, featured: true )

    entries = YearMap.new( Album.published, featured_tile: true ).entries

    assert_equal kept, entries.find { |entry| entry.year == :featured }.photo
    assert_not_equal kept, entries.find { |entry| entry.year == 2024 }.photo
  end

  private
    def album_in( year, title: "Album #{ Album.count }", date: nil, from: nil, published: true, listed: false, map_title: nil )
      date ||= year && Date.new( year, 6, 15 )
      Album.create!( title: title, published_at: ( 1.day.ago if published ), taken_from: from || date, taken_until: date, map_listed: listed, map_title: map_title )
    end

    def photo_in( album, position:, dwell: 0, featured: false )
      album.photos.create!( position: position, dwell_seconds: dwell, featured: featured )
    end

    def listed_entry_photo
      YearMap.new( Album.published ).entries.reject( &:year_tile? ).first.photo
    end
end

#	year_map_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
