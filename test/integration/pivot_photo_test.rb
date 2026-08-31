require "test_helper"

class PivotPhotoTest < ActionDispatch::IntegrationTest
  test "the main page carries the easter egg's photograph, not yet loaded, on the controller that swings it in" do
    get root_path

    assert_select "#pivot_photo[data-controller='pivot-photo'][data-pivot-photo-src-value*='EB145906']", count: 1
    assert_select "#pivot_photo #pivot_photo_swing[data-pivot-photo-target='swing'] img#pivot_photo_image[data-pivot-photo-target='image']", count: 1
    assert_select "#pivot_photo_image[src]", count: 0
    assert_select "#pivot_photo_image[data-controller~='squircle-clip']", count: 0
  end

  test "so does every other page, and it needs no profile photo to be shown" do
    sign_in_as( users( :one ) )

    [ see_path, read_path ].each do |path|
      get path

      assert_select "#pivot_photo[data-controller='pivot-photo']", count: 1
    end
  end

  test "the photograph it swings in is an asset the page can actually fetch" do
    get root_path

    src = css_select( "#pivot_photo" ).first[ "data-pivot-photo-src-value" ]
    get src

    assert_response :success
    # assert_equal "image/png", response.media_type
    # by its first four bytes, for the reason told in the next test: the media type is only there where the assets were precompiled
    assert_equal "\x89PNG".b, response.body.b[ 0, 4 ]
  end

  test "it carries a second photograph for Christmas day, another asset, the same cutout in a Santa hat, which the page can fetch just as well" do
    get root_path

    pivot = css_select( "#pivot_photo" ).first
    christmas = pivot[ "data-pivot-photo-christmas-src-value" ]

    assert_match( /EB145906A7534480030E8A5995278A5B700F368E3B84C2DC190EF99A1460B5D2/, christmas )
    assert_not_equal pivot[ "data-pivot-photo-src-value" ], christmas

    get christmas

    assert_response :success
    # a PNG, by its first four bytes, and not its media type: a file named with capitals, as his are, is served by Propshaft with none, unless it was
    # precompiled into public/assets, which is where the usual photograph gets its own from in this tree and Thruster gets both of them from live
    assert_equal "\x89PNG".b, response.body.b[ 0, 4 ]
  end

  # Karl, 2026-12-23: "You can't grab it everywhere on the picture aside from the fully transparent areas, only some edges. Fix it up." The header is as wide
  # as the window: in front of the photograph, it took the pointer in its place
  test "it is in front of the header of every page, and under the search" do
    photograph = layers_of( "#pivot_photo" )
    headers = layers_of( "#section_header" )

    assert_equal 1, photograph.size
    assert_not_empty headers
    assert_operator photograph.first, :>, headers.max
    assert_operator photograph.first, :<, ( layers_of( "#search_overlay" ) + layers_of( "#search_results" ) ).min
  end

  test "it is taken hold of by its handle alone, whose outline is that of the photograph, the usual one or the one for Christmas" do
    handles = rules.select { |selector, _| selector.start_with?( "#pivot_photo_swing" ) && selector.end_with?( "::before" ) }

    assert_equal 2, handles.size
    handles.each { |_, declarations| assert_match( /clip-path:\s*polygon\( evenodd,/, declarations ) }
    assert_includes handles.last.first, "EB145906A7534480030E8A5995278A5B700F368E3B84C2DC190EF99A1460B5D2"
    assert_equal [ handles.first.first ], rules.select { |selector, declarations| selector.include?( "#pivot_photo" ) && declarations.match?( /pointer-events:\s*auto/ ) }.map( &:first )
  end

  # what tells whether the outlines have to be traced again: they are these two files' own, and no other's
  test "the photographs are the ones the handle's outlines were traced round" do
    traced = {
      "EB145906A7534480030E8A5995278A5B700F368E3B84C2DC190EF99A1460B5DA.PNG" => "17562e8b67f7dc6db2520361440f4a7ffce4b5944580520fa7f10d26e40830bb",
      "EB145906A7534480030E8A5995278A5B700F368E3B84C2DC190EF99A1460B5D2.PNG" => "3cbf8ab932ebddf9f5b295d0e275541a42b0eb98cf74ee77f547228f5e4901af"
    }

    traced.each { |name, digest| assert_equal digest, Digest::SHA256.file( Rails.root.join( "app/assets/images", name ) ).hexdigest, "#{ name } has changed: trace the outline of #pivot_photo_swing::before, in style.css, round it again" }
  end

  private
    # every rule of the style sheets, its selector and its declarations, the comments aside
    def rules
      @rules ||= Rails.root.glob( "app/assets/stylesheets/*.css" ).sort.flat_map { |sheet| sheet.read.gsub( %r{/\*.*?\*/}m, "" ).scan( /([^{}]+)\{([^{}]*)\}/ ).map { |selector, declarations| [ selector.squish, declarations ] } }
    end

    # how high in the stack the rules that end in this selector put what they are about
    def layers_of( selector )
      rules.select { |name, _| name.end_with?( selector ) }.filter_map { |_, declarations| declarations[ /z-index:\s*(\d+)/, 1 ]&.to_i }
    end
end

#	pivot_photo_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
