require "test_helper"

# What keeps a picture's original from being fetched by anyone who has seen a picture of it: Active Storage's own blob routes are public, and the link to a rendition carries the signed id of the original it was made
# from. See config/initializers/active_storage_originals.rb
class OriginalsTest < ActionDispatch::IntegrationTest
  setup do
    @album = Album.create!( title: "Test Album" )
    @photo = @album.photos.create!( position: 1 )
    attach( @photo.image, "photograph.png" )
  end

  test "the original of a photograph is refused by every one of the blob routes" do
    blob = @photo.image.blob
    [ rails_blob_path( @photo.image ), rails_storage_proxy_path( @photo.image ), "/rails/active_storage/blobs/#{ blob.signed_id }/#{ blob.filename }" ].each do |path|
      get path
      assert_response :not_found, "#{ path } handed out the original"
    end
  end

  test "the id in the link to its rendition is the one that was asked for the original with, and the rendition is still served" do
    assert_includes rails_representation_path( @photo.web_image ), @photo.image.blob.signed_id

    get rails_representation_path( @photo.web_image )
    assert_response :redirect
    follow_redirect!
    assert_response :success
    assert_equal "image/jpeg", response.media_type
  end

  test "so is the original of a print, and of an album's own cover" do
    print = Print.create!
    attach( print.image, "print.png" )
    attach( @album.cover_photo, "cover.png" )

    [ print.image, @album.cover_photo ].each do |attachment|
      get rails_blob_path( attachment )
      assert_response :not_found, "#{ attachment.record_type } handed out the original"
    end
  end

  test "what the site serves from its blobs as it always did is served as it was: a journal's cover" do
    article = articles( :published )
    attach( article.cover_image, "cover.png" )

    get rails_blob_path( article.cover_image )
    assert_response :redirect
  end

  test "a picture that has no rendition to be shown by is shown as it is, and so is served" do
    @photo.image.attach( io: StringIO.new( "<svg xmlns='http://www.w3.org/2000/svg' width='4' height='4'/>" ), filename: "drawing.svg", content_type: "image/svg+xml", identify: false )
    assert_not @photo.image.variable?

    get rails_blob_path( @photo.image )
    assert_response :redirect
  end

  # Karl, 2026-12-22: "not the default webpages of Rails or the web browser"
  test "the refusal is answered with the site's error page, even to what asks for a picture" do
    detailed = Rails.application.env_config[ "action_dispatch.show_detailed_exceptions" ]
    Rails.application.env_config[ "action_dispatch.show_detailed_exceptions" ] = false
    get rails_blob_path( @photo.image ), headers: { "Accept" => "image/avif,image/webp,image/*;q=0.8,*/*;q=0.5" }

    assert_response :not_found
    assert_select "body.error_page #error_code a", text: "404"
  ensure
    Rails.application.env_config[ "action_dispatch.show_detailed_exceptions" ] = detailed
  end

  private
    def attach( attachment, filename )
      attachment.attach( io: File.open( flat_picture( 40, 30, "white" ).path ), filename: filename, content_type: "image/png" )
    end
end

#	originals_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
