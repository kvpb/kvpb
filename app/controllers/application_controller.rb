class ApplicationController < ActionController::Base
  include Authentication
  # The guest's language, their browser's own choice (Karl, 2026-12-22: "the user most likely chose to read and listen to his computer in this language"), never their country; a page differs with it, and says so
  before_action :choose_language
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  # allow_browser's own default block renders public/406-unsupported-browser.html directly, by file, never
  # raising anything — so it never reaches config.exceptions_app on its own, unlike every other status this
  # site answers with. This block is the site's own page instead, rendered the same way ErrorsController
  # renders it for anyone who does reach it that way
  allow_browser versions: :modern, block: -> { @status = 406; render "errors/show", layout: "error", status: :not_acceptable }

  private
    def choose_language
      Current.language = ManualTranslation.language_preferred( request.headers[ "Accept-Language" ] )
      response.headers[ "Vary" ] = ( response.headers[ "Vary" ].to_s.split( "," ).map( &:strip ) | [ "Accept-Language" ] ).join( ", " )
    end
end

#	application_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
