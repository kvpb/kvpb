# What keeps the original of a picture from being fetched. A page shows a picture by a rendition of it (see WebImage and Watermark), and the link to the rendition carries the signed id of the original it was made from, which is
# all that Active Storage's own blob routes ask for to hand out the original itself: they are public, and permanent, by design. Anyone who had seen a picture of the site could take that id out of its link and get the file as it came,
# with no notice of copyright on it, and every bit of its EXIF, the place it was taken at included. So those routes — redirect and proxy, and the bare one that is the redirect — answer "not found" for a blob that is the original of a picture
# something is made from: a Photo's, a Print's, an Album's own cover. Not for a blob that has nothing to be shown by but itself, an SVG, say, which a page shows as it is (see WebImage#web_image), nor for anything else the site
# serves from its blobs, a journal's cover, a profile photograph. The representation routes, which are how every rendition is served, are as they were: what they are asked for is signed, and can't be changed
module OriginalsStayHome
  extend ActiveSupport::Concern

  # what each kind of record keeps its picture's original as
  PICTURES = { "Photo" => "image", "Print" => "image", "Album" => "cover_photo" }.freeze

  included do
    before_action :refuse_an_original
  end

  private
    def refuse_an_original
      # head :not_found if @blob.variable? && PICTURES.any? { |record_type, name| @blob.attachments.exists?( record_type: record_type, name: name ) }
      # refused as anything that is not there, so that the site's own 404 answers, not the browser's page for an empty one (Karl, 2026-12-22: "not the default webpages of Rails or the web browser")
      raise ActiveRecord::RecordNotFound if @blob.variable? && PICTURES.any? { |record_type, name| @blob.attachments.exists?( record_type: record_type, name: name ) }
    end
end

Rails.application.config.to_prepare do
  [ ActiveStorage::Blobs::RedirectController, ActiveStorage::Blobs::ProxyController ].each { |controller| controller.include( OriginalsStayHome ) }
end

#	active_storage_originals.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
