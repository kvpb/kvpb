class Setting < ApplicationRecord
  has_secure_token :login_token
  has_one_attached :profile_photo

  # The parts of the site that have a front of their own, by the names the navigation gives them
  PARTS = %w[ journal gallery records videos code map ].freeze

  # The parts the navigation's drawer can be set for: those above, and the part about Karl, which is the front of the site, first
  NAV_PARTS = ( %w[ about ] + PARTS ).freeze

  # The parts where the word mark leads back to the part itself instead of to the front of the site: a list of names from PARTS, set from the back end, the gallery's alone to begin with
  normalizes :wordmark_stays_in, with: ->( parts ) { PARTS & Array( parts ).map( &:to_s ) }, apply_to_nil: true

  # The parts where the navigation's drawer closes by itself, once its header has left the window, instead of only by hand, with Escape: a list of names from NAV_PARTS, set from the back end, all of the parts but the one about Karl to begin with
  normalizes :nav_closes_itself_in, with: ->( parts ) { NAV_PARTS & Array( parts ).map( &:to_s ) }, apply_to_nil: true

  def self.current
    first_or_create!
  end

  def wordmark_stays_in?( part )
    wordmark_stays_in.include?( part.to_s )
  end

  def nav_closes_itself_in?( part )
    nav_closes_itself_in.include?( part.to_s )
  end

  def rotate_login_token!
    regenerate_login_token
    SettingMailer.login_token_rotated( self ).deliver_now
  end
end

#	setting.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
