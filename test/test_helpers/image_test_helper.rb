require "mini_magick"
require "tempfile"

# What the tests that look at a picture's own pixels share: a picture made to order, one stored picture brought out to a
# file to be looked at, and the box where one picture has been changed from another. Every file they make is kept in the
# project's own tmp, like everything else a test leaves behind
module ImageTestHelper
  # A picture of one flat colour — white, say, where the notice of copyright, being the picture's own negative, comes out
  # black, and nothing else about the picture can be mistaken for it
  def flat_picture( width, height, color, type: "png" )
    kept( Tempfile.new( [ "flat", ".#{ type }" ], Rails.root.join( "tmp" ).to_s ) ).tap do |file|
      MiniMagick.convert { |convert| convert << "-size" << "#{ width }x#{ height }" << "xc:#{ color }" << file.path }
    end
  end

  # What a stored picture — a blob, or a variant of one — holds, as a file of its own
  def downloaded( stored )
    kept( Tempfile.new( [ "shown", ".jpg" ], Rails.root.join( "tmp" ).to_s ) ).tap do |file|
      file.binmode
      file.write( stored.download )
      file.flush
    end
  end

  # Where two pictures of the same size differ: the smallest box around every pixel that is a fifth or more of the way
  # from one picture's value to the other's, as [ width, height, left, top ]
  def changed_box( original, marked )
    report = MiniMagick.convert do |convert|
      convert << original.to_s << marked.to_s << "-compose" << "difference" << "-composite" << "-colorspace" << "Gray" << "-threshold" << "20%" << "-trim" << "-format" << "%wx%h%O" << "info:"
    end
    # report.match( /\A(\d+)x(\d+)([+-]\d+)([+-]\d+)\z/ ).captures.map( &:to_i )
    # Where nothing at all has changed, what comes back is an empty box beyond the bottom right corner, which a test of
    # where the notice is takes for a notice in its right place: that is how a thumbnail without any went unnoticed
    # (2026-12-23, ImageMagick 7). So it is said here
    report.match( /\A(\d+)x(\d+)([+-]\d+)([+-]\d+)\z/ ).captures.map( &:to_i ).tap do |width, height|
      assert_operator [ width, height ].min, :>, 1, "nothing has changed in the picture"
    end
  end

  # How wide and how tall a picture is
  def dimensions_of( path )
    MiniMagick::Image.new( path.to_s ).dimensions
  end

  private
    # A Tempfile deletes its file when it is garbage collected, and a test that asks it only for its path — Watermark.apply( flat_picture( ... ).path, ... )
    # — leaves it free to be, halfway through the picture being read. Kept here, a picture lasts as long as the test does
    def kept( file )
      ( @kept_pictures ||= [] ) << file
      file
    end
end

#	image_test_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
