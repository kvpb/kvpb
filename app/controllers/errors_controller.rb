# ActionController::Base directly, not ApplicationController: this is what an old browser is sent to once
# ApplicationController's own allow_browser turns it away, so inheriting that same check back would turn this
# page away too, in a loop. Nothing here needs a signed-in session either — every one of these is a page
# anybody, browser or session however broken, has to be able to see
class ErrorsController < ActionController::Base
  layout "error"

  # One action for every one of them: the five Rails itself ever raises on its own, arriving here by
  # PATH_INFO rewritten to "/#{status}" (config.exceptions_app), and any other three digits at all,
  # arriving here by someone typing kvpb.fr/503 (or any of the rest) directly — the easter egg
  def show
    @status = params[ :status ].to_i
    # A real error, one Rails itself raised, arrives here with the exception in the request's env (ActionDispatch::ShowExceptions sets it before it calls config.exceptions_app); one typed directly,
    # kvpb.fr/403, has none: it is the fake one, the easter egg's, which has an easter egg of its own, the rewriting of its two lines (Karl, 2026-12-21: "This for example is a real error page, isn't affected
    # by this easter egg within the easter egg.")
    @fake = request.get_header( "action_dispatch.exception" ).nil?
    # and only an error's rewrites itself: 'I am Error.' has no business on the page of 200 (Karl, 2026-12-25: "The 'I am Error.' easter egg must be triggered only on the fake HTTP response pages with true counterparts in these
    # ranges.", those of the client's errors, 400 to 499, and of the server's, 500 to 599)
    @rewritten = @fake && HttpStatusRegistry.error?( @status )
    # "And when the website will automatically translate itself into French or German, it'll be linked to the 'fr-FR' or 'de-DE' variants accordingly." It does now, by the browser's language, and so does the
    # link to MDN.
    Current.language = ManualTranslation.language_preferred( request.headers[ "Accept-Language" ] )
    # render "errors/show", status: @status
    # always the page, whatever was being asked for: a refused picture arrives here still asking for a picture, and there is no such page
    # render "errors/show", status: @status, formats: :html
    # an error's page is answered with its own status; any other's with 200, as the page it is: a browser shows nothing of a 100, a 204 or a 304, and waits for more, stays where it was or looks into its cache
    render "errors/show", status: ( HttpStatusRegistry.error?( @status ) ? @status : :ok ), formats: :html
  end
end

#	errors_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
