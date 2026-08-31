require "mini_magick"
require "tempfile"

# The notice of copyright every photograph the site shows carries, burned into the picture itself rather than laid over it
# by the page — so it travels with the file wherever the picture is saved or shared, which no style sheet can promise.
# Set in negative: where the type falls, the picture is inverted, so it reads on a pale sky and a dark street alike and
# adds nothing of its own to the picture — only turns what is already there. Arial, at the bottom right, one hundredth of
# the picture's height in size
#
# It is only ever put on a copy. The original stays in storage as it came, with its own name and its own bytes, and is
# what everything is made from
class Watermark
  TEXT = "© KARL VINCENT PIERRE BERTIN".freeze
  HEIGHT = 0.01
  QUALITY = 88
  TRACKING = 0.08
  FONT_FILE = Rails.root.join( "public", "fonts", "arial-regular.ttf" )

  # Everything that decides how the notice looks, in the one place a variant's own name is made from — so a rendition
  # already stored is never mistaken for one made with a different notice, and every one of them is remade as soon as
  # any of this is changed
  def self.options
    { text: TEXT, height: HEIGHT, quality: QUALITY, tracking: TRACKING }
  end

  # The picture at +source+, written to +destination+ as a JPEG with the notice on it. Only the colour profile goes along
  # with it: every other piece of metadata — where it was taken above all — stays in the original
  #
  # The type is drawn white on black into a mask of its own, the size of the picture, and the picture's own negative
  # is let through that mask over the picture: so the edges of the letters are inverted by exactly as much as they cover
  # a pixel, not by all of it. Two plain ImageMagick commands, which the ImageMagick 6 the production image had
  # until 2026-12-23 and the 7 it has had since, as a Mac does, read alike, all but a layer of transparency: that one is
  # taken off first, below
  def self.apply( source, destination, options = self.options )
    width, height = MiniMagick::Image.new( source.to_s ).dimensions
    size = height * options[ :height ]

    Tempfile.create( [ "watermark", ".png" ] ) do |mask|
      MiniMagick.convert do |convert|
        convert << "-size" << "#{ width }x#{ height }" << "xc:black"
        convert << "-density" << "72" << "-font" << font << "-pointsize" << number( size ) << "-kerning" << number( size * options[ :tracking ] )
        convert << "-fill" << "white" << "-gravity" << "SouthEast" << "-annotate" << "+#{ number( size ) }+#{ number( size * 0.8 ) }" << options[ :text ]
        convert << "-colorspace" << "Gray" << "-depth" << "8" << mask.path
      end

      MiniMagick.convert do |convert|
        # convert << source.to_s
        # Without its layer of transparency, if it has one: cutting a thumbnail out of a picture in colour gives it one,
        # opaque all over, and with it ImageMagick 7 leaves the notice out altogether, without a word (2026-12-23). What
        # comes out is a JPEG, which has none in any case
        convert << source.to_s << "-alpha" << "off"
        convert.stack { |negative| negative << "+clone" << "-negate" }
        convert << mask.path << "-composite"
        convert << "+profile" << "!icc,*" << "-interlace" << "Plane" << "-sampling-factor" << "4:2:0" << "-quality" << options[ :quality ].to_s
        convert << "jpeg:#{ destination }"
      end
    end
    destination
  end

  def self.font
    FONT_FILE.exist? ? FONT_FILE.to_s : "Arial"
  end
  private_class_method :font

  def self.number( value )
    value.round( 2 ).to_s
  end
  private_class_method :number
end

#	watermark.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
