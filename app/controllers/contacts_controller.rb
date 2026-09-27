class ContactsController < ApplicationController
  # include ManualTranslation

  # rate_limit to: 5, within: 1.minute, only: :create, with: -> { redirect_back_or_to root_path, alert: "Try again later." }
  # rate_limit to: 5, within: 1.minute, only: :create, with: -> { redirect_back_or_to root_path, alert: manually_translate( "Try again later." ) }
  # What the server refuses is answered with the site's own error page, its code linking to the page of MDN that explains it, in the visitor's language, and not with a line of text over the front page (Karl,
  # 2026-12-22: "The error message of the server should be an error page with a link to the documentation of Mozilla, not the default webpages of Rails or the web browser.")
  rate_limit to: 5, within: 1.minute, only: :create, with: -> { error_page( 429 ) }

  def create
    if honeypot_tripped?
      flash[ :message_sent ] = true
      redirect_back_or_to root_path
      return
    end

    @message = Message.new( message_params )
    if @message.save
      flash[ :message_sent ] = true
      redirect_back_or_to root_path
    else
      # redirect_back_or_to root_path, alert: @message.errors.full_messages.to_sentence
      error_page( 422 )
    end
  end

  private
    # the same page as every other error of the site, as ApplicationController already answers a browser too old for it
    def error_page( status )
      @status = status
      render "errors/show", layout: "error", status: status
    end

    def honeypot_tripped?
      params.dig( :message, :website ).present?
    end

    def message_params
      params.require( :message ).permit( :name, :phone_number, :email_address, :body )
    end
end

#	contacts_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
