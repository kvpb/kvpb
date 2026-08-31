# What puts the notice of copyright on every picture the site shows — see Watermark for what it is and how it is set. A
# variant that asks for it is made in two steps instead of one: everything else it asks for first — the rotation a camera
# recorded, a resize, a crop, and, before any of those, a RAW developed by RawDeveloper — to a copy that loses nothing,
# and only then the notice, written into the one JPEG that is ever kept. So a picture is compressed once, never twice, and
# the type is set against the size the picture is actually shown at rather than the size it was taken at
#
# "watermark" is no ImageMagick operation, so it never reaches ImageMagick as one. A variant that doesn't ask for it, like
# the JPEG made of a HEIC only so that its EXIF can be read, goes through exactly as it always did
require "exifr/jpeg"

module WatermarkAfterwards
  # A JPEG is decoded at a half, a quarter or an eighth of its size when it is that many times larger than this, on its longest side: twice the 3200 a photograph is
  # shown at, which keeps a rendition as sharp as if it had been made from the whole
  JPEG_FLOOR = 6400

  private
    def process( file, format: )
      return super unless transformations[ :watermark ]
      @jpeg_size = jpeg_size_hint( file )
      lossless = super( file, format: "png" )
      watermarked = Tempfile.new( [ "watermarked", ".#{ format }" ] )
      Watermark.apply( lossless.path, watermarked.path, Watermark.options.merge( transformations[ :watermark ] ) )
      watermarked
    rescue StandardError
      watermarked&.close!
      raise
    ensure
      lossless&.close!
    end

    # The copy handed from the first step to the second is written at the lowest compression PNG has: it exists for
    # the length of one variant, and nothing is gained by squeezing it
    def operations
      return super unless transformations[ :watermark ]
      operations = super.reject { |name, _| name.to_s == "watermark" }
      operations << [ :loader, { define: { jpeg: { size: @jpeg_size } } } ] if @jpeg_size
      operations << [ :saver, { quality: 12 } ]
    end

    # ImageMagick turns away a picture wider or taller than its policy allows — 16,000 pixels on the server, and 32,000 since 2026-12-23 — before it has been asked to make it smaller, and a panorama of 16,382 was never shown
    # for it, nor was the middle of it, which the map of the years wants. A JPEG can be decoded already smaller, by libjpeg, from a hint of the size wanted: the largest fraction of it, down to an
    # eighth, that keeps its longest side above JPEG_FLOOR. Its size is read from its own header, by EXIFR, since ImageMagick refuses to say it either, and the hint is rounded down, so that a width
    # that is odd cannot turn a half into the whole. Nothing for a picture that is not that large, nor for one that is not a JPEG, which is made as it always was
    def jpeg_size_hint( file )
      jpeg = EXIFR::JPEG.new( file.path )
      divisor = 1
      divisor *= 2 while divisor < 8 && [ jpeg.width, jpeg.height ].max / ( divisor * 2 ) >= JPEG_FLOOR
      "#{ [ jpeg.width / divisor, 1 ].max }x#{ [ jpeg.height / divisor, 1 ].max }" if divisor > 1
    rescue StandardError
      nil
    end
end

Rails.application.config.to_prepare do
  ActiveStorage::Transformers::ImageProcessingTransformer.prepend( WatermarkAfterwards )
end

#	active_storage_watermark.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
