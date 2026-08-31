class Setting < ApplicationRecord
  has_secure_token :login_token
  has_one_attached :profile_photo

  # The parts of the site that have a front of their own, by the names the navigation gives them
  PARTS = %w[ journal gallery records videos code map ].freeze

  # The parts the navigation's drawer can be set for: those above, and the part about Karl, which is the front of the site, first
  NAV_PARTS = ( %w[ about ] + PARTS ).freeze

  # The parts where the word mark leads back to the part itself instead of to the front of the site: a list of names from PARTS, set from the back end, the gallery's alone to begin with
  # (it was, until 2026-12-21, when Karl un-set the gallery's: "clicking the word mark must bring back to the root of the website" — none to begin with now)
  normalizes :wordmark_stays_in, with: ->( parts ) { PARTS & Array( parts ).map( &:to_s ) }, apply_to_nil: true

  # The parts where the navigation's drawer closes by itself, once its header has left the window, instead of only by hand, with Escape: a list of names from NAV_PARTS, set from the back end, all of the parts but the one about Karl to begin with
  normalizes :nav_closes_itself_in, with: ->( parts ) { NAV_PARTS & Array( parts ).map( &:to_s ) }, apply_to_nil: true

  # Whatever could be done in several ways is done in all of them (Karl, 2026-12-25: "if options must be chosen, […] code them all, and I'll pick the best later"). The first of each list is what visitors get as long as no other is picked, from the back end
  CHOICES = {
    journal_format: %w[ eight seven six modern today random ],
    journal_width: %w[ fixed widen more ],
    journal_text: %w[ beginning whole ],
    journal_order: %w[ latest hand ],
    journal_older: %w[ pages years ],
    journal_bar: %w[ straight sloped ],
    journal_news: %w[ none still running ],
    journal_text_file: %w[ markdown raw ],
    files_log: %w[ kept pruned ],
    code_list: %w[ lines cards ],
    code_dates: %w[ ago date ],
    code_forks: %w[ hidden shown ],
    code_long_lines: %w[ wrap scroll ],
    code_colorblind: %w[ precalculated live ],
    code_rain: %w[ faint strong none ],
    code_rain_glyphs: %w[ katakana code ],
    map_ground: %w[ drawing streets satellite ],
    map_gallery: %w[ shown hidden ],
    map_names: %w[ hidden shown ],
    map_switch: %w[ none colorblind ],
    dyslexic_typeface: %w[ arial opendyslexic ],
    switch_colors: %w[ inverted same ],
    dyslexic_icon: %w[ letters mirror ],
    colorblind_icon: %w[ cones halves ],
    switch_memory: %w[ session kept ],
    announcements: %w[ names part ],
    cursor_shapes: %w[ same system ]
  }.freeze

  normalizes :choices, with: ->( choices ) { choices.to_h.stringify_keys.select { |name, value| CHOICES[ name.to_sym ]&.include?( value ) } }, apply_to_nil: true

  # The parts the menu doesn't show, whether they are empty or not: a list of names from PARTS, set from the back end
  normalizes :parts_hidden, with: ->( parts ) { PARTS & Array( parts ).map( &:to_s ) }, apply_to_nil: true

  # The parts that have the running announcements behind them, as the front of the site does (Karl, 2026-12-21: "other parts of the website could use it"): a list of names from ANNOUNCEMENT_PARTS, set from the back end, the map to begin with (2026-12-26: "The background announcement text is displayed on the map part of the web app."), and never the gallery ("The gallery mustn't distract the guest")
  ANNOUNCEMENT_PARTS = ( PARTS - %w[ gallery ] ).freeze

  normalizes :announcements_in, with: ->( parts ) { ANNOUNCEMENT_PARTS & Array( parts ).map( &:to_s ) }, apply_to_nil: true

  # The pieces of the code part's pages, all shown to begin with: Karl means to trim them, one by one (2026-12-23: "je pense que je vais épurer")
  CODE_PIECES = %w[ description activity languages license clone archives history branches tags contributors search last_commit ages messages blame raw github ].freeze

  normalizes :code_pieces_hidden, with: ->( pieces ) { CODE_PIECES & Array( pieces ).map( &:to_s ) }, apply_to_nil: true

  # the form ticks the pieces that are shown
  def code_pieces_shown=( pieces )
    self.code_pieces_hidden = CODE_PIECES - Array( pieces )
  end

  def choice( name )
    choices.fetch( name.to_s, CHOICES.fetch( name ).first )
  end

  # the form ticks the parts that are shown
  def parts_shown=( parts )
    self.parts_hidden = PARTS - Array( parts )
  end

  def part_hidden?( part )
    parts_hidden.include?( part.to_s )
  end

  def self.current
    first_or_create!
  end

  def announcements_in?( part )
    announcements_in.include?( part.to_s )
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
