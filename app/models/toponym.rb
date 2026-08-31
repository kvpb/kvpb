# The capitals of a place's name, as the highest authority of its own language gives them (Karl, 2026-12-25). A file made elsewhere has them the English way: "Musée du Louvre", where the Académie française writes "le musée du Louvre".
# The noun that says what a place is has none in French, and none in Spanish for streets and seas ; in English and in German it has one, and in Italian it may. The word itself tells the language, so one that begins names in another, as "Port" does "Port Elizabeth", counts only before what can't be anything else
module Toponym
  # Académie française, Dictionnaire, ninth edition, by its own examples: la tour Eiffel, le mont Blanc, la place Vendôme, le parc national de la Vanoise, l'église Saint-Étienne-du-Mont
  FRENCH = %w[
    abbaye aiguille allée archipel baie basilique bois boulevard cap cathédrale chapelle château cimetière citadelle colline désert détroit église faubourg fontaine forêt gare golfe hôpital hôtel
    île îles jardin jardins lac marché mer mont monts musée obélisque océan opéra parc péninsule phare place pointe pont porte quai rue tour
  ].freeze
  FRENCH_BEFORE_DE = %w[ avenue butte canal cirque col colonne dune dunes esplanade falaise falaises fort gorge gorges grotte grottes halles palais passage plateau port prison ].freeze

  # Real Academia Española, Diccionario panhispánico de dudas, "mayúsculas", 5.2.13 and 5.2.18: la calle Alcalá, la plaza Mayor, el océano Pacífico ; but la Torre Eiffel, 5.2.21
  SPANISH = %w[ avenida calle carretera cordillera océano paseo ].freeze
  SPANISH_BEFORE_DE = %w[ golfo plaza ].freeze

  # with two nouns, or with a capital by exception
  PHRASES = { "Arc de Triomphe" => "arc de triomphe", "Hôtel de Ville" => "hôtel de ville", "Plaza Mayor" => "plaza Mayor", "Jardin des Plantes" => "Jardin des Plantes", "Pont Neuf" => "Pont Neuf" }.freeze

  # "Église", or "Eglise" as it is often written, by "église"
  SMALL = ( FRENCH + FRENCH_BEFORE_DE + SPANISH + SPANISH_BEFORE_DE ).flat_map { |noun| [ [ noun.capitalize, noun ], [ I18n.transliterate( noun[ 0 ] ).upcase + noun[ 1.. ], noun ] ] }.to_h.freeze

  ARTICLE = /(?<article>L[ea] |Les |L['’])?/
  NAME = /(?: \p{Ll}[\p{Ll}'’-]*)* (?:[dl]['’])?\p{Lu}/ # "de la Concorde", "Vendôme", "national de la Vanoise"
  DE = / (?:d[eu]|des|del|Sainte?|d['’]\p{Lu})\b/

  def self.capitalize( name )
    capitals = ->( nouns ) { Regexp.union( SMALL.filter_map { |noun, small| noun if nouns.include?( small ) } ) }
    @pattern ||= /\A#{ ARTICLE }(?<noun>#{ Regexp.union( PHRASES.keys ) }\b|#{ capitals.( FRENCH + SPANISH ) }(?=#{ NAME })|#{ capitals.( FRENCH_BEFORE_DE + SPANISH_BEFORE_DE ) }(?=#{ DE })(?=#{ NAME }))/
    name.sub( @pattern ) { "#{ $~[ :article ]&.downcase }#{ PHRASES[ $~[ :noun ] ] || SMALL[ $~[ :noun ] ] }" }
  end
end

#	toponym.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
