require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "photo_tag hands a photograph to the squircle controller" do
    assert_includes photo_tag( "/photo.jpg", class: "album_photo" ), 'data-controller="squircle-clip"'
  end

  test "photo_tag adds to the controllers a photograph already has, and doesn't replace them" do
    html = photo_tag( "/photo.jpg", data: { controller: "dwell-tracker", dwell_tracker_photo_id_value: 3 } )

    assert_includes html, 'data-controller="dwell-tracker squircle-clip"'
    assert_includes html, 'data-dwell-tracker-photo-id-value="3"'
  end

  test "photo_tag keeps the other options of the image" do
    html = photo_tag( "/photo.jpg", class: "album_photo", draggable: false, data: { squircle_clip_radius_value: 10 } )

    assert_includes html, 'class="album_photo"'
    assert_includes html, 'draggable="false"'
    assert_includes html, 'data-squircle-clip-radius-value="10"'
  end

  test "lazy_picture holds a picture back, and keeps the room it will take, once that is known" do
    photo = Photo.new
    photo.define_singleton_method( :web_size ) { [ 3200, 2133 ] }

    assert_equal( { width: 3200, height: 2133, loading: "lazy" }, lazy_picture( photo ) )
  end

  test "lazy_picture asks for nothing when nothing is known of the picture, which is then simply fetched at once" do
    assert_equal( {}, lazy_picture( Photo.new ) )
  end

  test "a page of the gallery is called by its year, or sometime, or — to the back end and a screen reader alone — the featured works" do
    assert_equal "the featured works", gallery_page_title( :featured )
    assert_equal "sometime", gallery_page_title( :undated )
    assert_equal 2024, gallery_page_title( 2024 )
  end

  test "page zero is the gallery's own address, and every other page asks for itself by name" do
    assert_equal see_path, gallery_page_path( :featured )
    assert_equal "/gallery?year=2024", gallery_page_path( 2024 )
    assert_equal "/gallery?year=undated", gallery_page_path( :undated )
  end

  test "a square of the map leads to its year's page, to its album's own page, or to its single photograph on its year's page" do
    trip = Album.create!( title: "Trip", map_listed: true )
    2.times { |i| trip.photos.create!( position: i + 1 ) }
    shot = Album.create!( title: "Shot", map_listed: true )
    shot.photos.create!( position: 1 )

    assert_equal "/gallery?year=2024", year_map_path( YearMap::Entry.new( year: 2024 ) )
    assert_equal "/gallery?year=undated", year_map_path( YearMap::Entry.new( year: :undated ) )
    assert_equal album_path( trip ), year_map_path( YearMap::Entry.new( year: 2024, album: trip ) )
    assert_equal "/gallery?year=2024#album-shot", year_map_path( YearMap::Entry.new( year: 2024, album: shot ) )
  end

  test "year_map_line sizes a line by the width of its text as it is read, not as it is written" do
    line = year_map_line( "year_map_title", "<b>Rock</b> &amp; roll".html_safe )

    assert_includes line, 'class="year_map_title"'
    assert_includes line, "--label_ems: #{ ArialBold.ems( "Rock & roll" ) }"
  end

  test "year_map_line escapes what is not safe, and says nothing of the width of nothing" do
    assert_includes year_map_line( "year_map_date", "<i>" ), "&lt;i&gt;"
    assert_no_match( /style/, year_map_line( "year_map_date", "" ) )
    assert_includes year_map_line( "year_map_year", 2024 ), 'style="--label_ems: 2.224"'
  end

  test "year_map_line measures what is read, in capitals, and never sets a line in small caps, which two browsers size differently" do
    line = year_map_line( "year_map_year", "sometime" )

    assert_includes line, "--label_ems: #{ ArialBold.ems( "sometime" ) }"
    assert_includes line, 'class="year_map_year"'
    assert_not_includes line, "small"
  end

  test "gallery_step_label names the page before, the page after and, on page zero, the last one by the kind of page they are" do
    assert_equal "previous year", gallery_step_label( :previous )
    assert_equal "next year", gallery_step_label( :next, :year )
    assert_equal "previous event", gallery_step_label( :previous, :event )
    assert_equal "next still", gallery_step_label( :next, :still )
    assert_equal "last year", gallery_step_label( :last )
    assert_equal "last event", gallery_step_label( :last, :event )
    assert_equal "last still", gallery_step_label( :last, :still )
  end

  test "gallery_step_label says this year of the current year, entire, and last year of any other, and only on page zero's own button" do
    assert_equal "this year", gallery_step_label( :last, :year, to: Date.current.year )
    assert_equal "last year", gallery_step_label( :last, :year, to: Date.current.year - 1 )
    assert_equal "last year", gallery_step_label( :last, :year, to: 2019 )
    assert_equal "last year", gallery_step_label( :last, :year, to: :undated )
    assert_equal "last event", gallery_step_label( :last, :event, to: Date.current.year )
    assert_equal "previous year", gallery_step_label( :previous, :year, to: Date.current.year )
    assert_equal "next year", gallery_step_label( :next, :year, to: Date.current.year )
  end

  test "footer_button is a link inside a squircle-filled wrapper, set like the send button of the contact form" do
    assert_dom_equal(
      '<span class="footer_button" data-controller="squircle-fill"><a data-controller="blink-on-press" href="/gallery?year=2023">previous year</a></span>',
      footer_button( "previous year", "/gallery?year=2023" )
    )
  end
end

#	application_helper_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
