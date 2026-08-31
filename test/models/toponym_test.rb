require "test_helper"

class ToponymTest < ActiveSupport::TestCase
  test "in French the noun that says what a place is has no capital, as the Académie writes it" do
    {
      "Musée du Louvre" => "musée du Louvre", "Tour Eiffel" => "tour Eiffel", "La Tour Eiffel" => "la tour Eiffel", "Mont Blanc" => "mont Blanc", "Place Vendôme" => "place Vendôme", "Place de la Concorde" => "place de la Concorde",
      "Rue de Rivoli" => "rue de Rivoli", "Église Saint-Étienne-du-Mont" => "église Saint-Étienne-du-Mont", "Eglise Saint-Étienne-du-Mont" => "église Saint-Étienne-du-Mont", "Île de Ré" => "île de Ré", "Ile de Ré" => "île de Ré",
      "Îles Britanniques" => "îles Britanniques", "Parc national de la Vanoise" => "parc national de la Vanoise", "Gorges du Tarn" => "gorges du Tarn", "Avenue des Champs-Élysées" => "avenue des Champs-Élysées", "Canal du Midi" => "canal du Midi",
      "Palais de l'Élysée" => "palais de l'Élysée", "Gare de l’Est" => "gare de l’Est", "Fort de Vaux" => "fort de Vaux", "Dune du Pilat" => "dune du Pilat", "Cap Fréhel" => "cap Fréhel", "Porte Saint-Denis" => "porte Saint-Denis", "Porte Dorée" => "porte Dorée",
      "Arc de Triomphe" => "arc de triomphe", "L'Arc de Triomphe de l'Étoile" => "l'arc de triomphe de l'Étoile", "Hôtel de Ville" => "hôtel de ville"
    }.each { |given, right| assert_equal right, Toponym.capitalize( given ) }
  end

  test "in Spanish streets and seas have none, and monuments have one, as the Academia writes them" do
    { "Calle Alcalá" => "calle Alcalá", "Plaza Mayor" => "plaza Mayor", "Plaza de España" => "plaza de España", "Océano Pacífico" => "océano Pacífico", "Golfo de México" => "golfo de México", "Cordillera Cantábrica" => "cordillera Cantábrica" }.each { |given, right| assert_equal right, Toponym.capitalize( given ) }
    [ "Torre Eiffel", "Puerta de Alcalá", "Catedral de Santiago", "Sierra Nevada", "Río de Janeiro", "Mar del Plata" ].each { |name| assert_equal name, Toponym.capitalize( name ) }
  end

  test "a name that is right is left as it is, in any language" do
    [
      "Mont-Saint-Michel", "Le Havre", "La Tour-du-Pin", "Pont-l'Évêque", "Fort-de-France", "Fontaine-de-Vaucluse", "Jardin des Plantes", "Musée océanographique", "Bibliothèque nationale de France", "Massif central", "cap Fréhel", "musée du Louvre",
      "Grand Canyon", "Monument Valley", "Tower Bridge", "Fort Worth", "Port Elizabeth", "Port of Spain", "Canal Street", "Avenue of the Americas", "Plaza Hotel", "Passage to India",
      "Brandenburger Tor", "Schwarzwald", "Palais Schaumburg", "Museum Ludwig", "Piazza San Marco", "Monte Bianco", "Golfo di Napoli", "Grotte di Castellana", "Pompei", "Reykjavík", "東京", "Ξάνθη", ""
    ].each { |name| assert_equal name, Toponym.capitalize( name ) }
  end
end

#	toponym_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
