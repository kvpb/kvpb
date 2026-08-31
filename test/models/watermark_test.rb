require "test_helper"
require "exifr/jpeg"

class WatermarkTest < ActiveSupport::TestCase
  test "the notice is the copyright sign and Karl's full name in capitals, spelled exactly so" do
    assert_equal "© KARL VINCENT PIERRE BERTIN", Watermark::TEXT
    assert_equal Watermark::TEXT, Watermark.options[ :text ]
  end

  test "it is set at the bottom right, in type a hundredth of the picture's height, whatever the picture's size or shape" do
    [ [ 1000, 1000 ], [ 2000, 2000 ], [ 1600, 1066 ], [ 800, 2000 ] ].each do |width, height|
      box_width, box_height, left, top, = notice_on( width, height, "white" )

      assert_operator box_height, :>=, height * 0.006, "#{ width }x#{ height }: letters too small"
      assert_operator box_height, :<=, height * 0.010, "#{ width }x#{ height }: letters too large"
      assert_operator left, :>, width / 2, "#{ width }x#{ height }: not on the right"
      assert_operator top, :>, height * 0.95, "#{ width }x#{ height }: not at the bottom"
      assert ( width - ( left + box_width ) ).between?( height * 0.005, height * 0.02 ), "#{ width }x#{ height }: right margin"
      assert ( height - ( top + box_height ) ).between?( height * 0.005, height * 0.02 ), "#{ width }x#{ height }: bottom margin"
    end
  end

  test "it grows with the picture: twice as tall a picture carries letters twice as tall" do
    _, small, = notice_on( 1000, 1000, "white" )
    _, large, = notice_on( 2000, 2000, "white" )

    assert_in_delta 2.0, large.to_f / small, 0.35
  end

  test "it is the picture's own negative: black where the picture is white, white where it is black" do
    on_white = Tempfile.new( [ "marked", ".jpg" ], Rails.root.join( "tmp" ).to_s )
    on_black = Tempfile.new( [ "marked", ".jpg" ], Rails.root.join( "tmp" ).to_s )
    Watermark.apply( flat_picture( 1000, 1000, "white" ).path, on_white.path )
    Watermark.apply( flat_picture( 1000, 1000, "black" ).path, on_black.path )

    assert_equal "0", extreme( on_white, "minima" )
    assert_equal "1", extreme( on_black, "maxima" )
  end

  test "it is put on a picture that comes with a layer of transparency, as every thumbnail in colour does once it is cut" do
    cut = flat_picture( 640, 640, "#ffe0b0" )
    MiniMagick.convert { |convert| convert << cut.path << "-alpha" << "set" << "-define" << "png:color-type=6" << cut.path }
    marked = Tempfile.new( [ "marked", ".jpg" ], Rails.root.join( "tmp" ).to_s )

    Watermark.apply( cut.path, marked.path )

    width, _, left, top = changed_box( flat_picture( 640, 640, "#ffe0b0" ).path, marked.path )
    assert_operator width, :>, 100
    assert_operator left, :>, 320
    assert_operator top, :>, 600
  end

  test "the rest of the picture is exactly as it was" do
    marked = Tempfile.new( [ "marked", ".jpg" ], Rails.root.join( "tmp" ).to_s )

    Watermark.apply( flat_picture( 1600, 1200, "white" ).path, marked.path )

    above = MiniMagick.convert { |convert| convert << marked.path << "-crop" << "1600x1100+0+0" << "-format" << "%[fx:minima]" << "info:" }
    assert_equal "1", above
  end

  test "what comes out is one JPEG, as large as what went in" do
    source = flat_picture( 1234, 777, "gray" )
    marked = Tempfile.new( [ "marked", ".jpg" ], Rails.root.join( "tmp" ).to_s )

    Watermark.apply( source.path, marked.path )

    assert_equal [ 1234, 777 ], dimensions_of( marked.path )
    assert_equal "JPEG", MiniMagick::Image.new( marked.path ).type
  end

  test "none of the picture's metadata goes with it, where it was taken above all" do
    marked = Tempfile.new( [ "marked", ".jpg" ], Rails.root.join( "tmp" ).to_s )
    assert EXIFR::JPEG.new( file_fixture( "sample_full_exif.jpg" ).to_s ).exif?

    Watermark.apply( file_fixture( "sample_full_exif.jpg" ), marked.path )

    assert_not EXIFR::JPEG.new( marked.path ).exif?
  end

  test "the original is never written to" do
    original = Tempfile.new( [ "original", ".jpg" ], Rails.root.join( "tmp" ).to_s )
    FileUtils.cp( file_fixture( "sample_full_exif.jpg" ), original.path )
    before = Digest::SHA256.file( original.path ).hexdigest
    marked = Tempfile.new( [ "marked", ".jpg" ], Rails.root.join( "tmp" ).to_s )

    Watermark.apply( original.path, marked.path )

    assert_equal before, Digest::SHA256.file( original.path ).hexdigest
  end

  private
    # [ width, height, left, top ] of the box the notice takes up on a flat picture of that size and colour
    def notice_on( width, height, color )
      source = flat_picture( width, height, color )
      marked = Tempfile.new( [ "marked", ".jpg" ], Rails.root.join( "tmp" ).to_s )
      Watermark.apply( source.path, marked.path )
      changed_box( source.path, marked.path )
    end

    def extreme( file, which )
      MiniMagick.convert { |convert| convert << file.path << "-format" << "%[fx:#{ which }]" << "info:" }
    end
end

#	watermark_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
