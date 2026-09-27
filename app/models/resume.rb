# The timeline and the lists of the page about Karl, written here, in the code, and read from no table of the database (Karl, 2026-12-22: "having dropped the MOODLE-objects-esque approach means the timeline, languages et cetera
# can be hard-coded instead of stored in a variable database, right?"). What is written here is what the page showed that day, and the certificate he had forgotten, and nothing finer than the page: this code is public, so a date is a year
# and a month, as the page writes them.
module Resume
  Item = Struct.new( :name, :badge_url )

  # A milestone, held as a struct of C would hold it (Karl, 2026-12-25: "Relying on C-struct-like variables would make it behave right automatically"): its own dates put it in its place, wherever it is written in the list below,
  # and a field that isn't one of these is refused
  Entry = Struct.new( :kind, :starts_on, :ends_on, :date_label, :date_label_ends_on, :title, :organization, :location, keyword_init: true ) do
    # a birth is written without its date, this code being public: the one whose years are told is where they end, and the one before any date comes before all
    def began_on
      starts_on || date_label_ends_on || Date.new( -4712 )
    end
  end

  # the most recent first, as the page shows them, which sorts them by itself: they may be written in any order. A stretch of time that nothing here covers is filled by itself with "It's a secret to everybody." (Milestone.chronological_with_gaps), and an entry with no end is still going on
  TIMELINE = [
    # { kind: :education, starts_on: Date.new( 2024, 8 ), ends_on: Date.new( 2024, 8 ), title: "certificat de compétences de citoyen de sécurité civile (PSC1)", organization: "Secouristes Français Croix Blanche", location: "France" },
    # the course is what was lived, and its certificate goes among the degrees (Karl, 2026-12-23: "You put the certificat in the timeline. The certificat should have been sorted out among the degrees. It’s the formation itself that should be mentioned in the timeline.")
    { kind: :education, starts_on: Date.new( 2024, 8 ), ends_on: Date.new( 2024, 8 ), title: "formation de prévention et secours civiques de niveau 1 (PSC1)", organization: "Secouristes Français Croix Blanche", location: "France" },
    { kind: :education, starts_on: Date.new( 2023, 9 ), title: "licence “accès santé” de sciences formelles, sciences de la matière, sciences de la nature et sciences de la vie majeure MOrga", organization: "Sorbonne Université", location: "France" },
    { kind: :work, starts_on: Date.new( 2023, 7 ), ends_on: Date.new( 2023, 8 ), title: "équipier polyvalent", organization: "Ép!c", location: "France" },
    { kind: :education, starts_on: Date.new( 2021, 1 ), ends_on: Date.new( 2022, 6 ), title: "elite software engineering program", organization: "Qwasar Silicon Valley", location: "Internet" },
    { kind: :work, starts_on: Date.new( 2020, 8 ), ends_on: Date.new( 2020, 8 ), title: "équipier polyvalent", organization: "Biscuiteries de la Côte d’Émeraude", location: "France" },
    { kind: :education, starts_on: Date.new( 2019, 9 ), ends_on: Date.new( 2019, 12 ), title: "machine learning", organization: "Stanford University", location: "Internet" },
    { kind: :work, starts_on: Date.new( 2018, 2 ), ends_on: Date.new( 2018, 4 ), title: "stagiaire-psychologue", organization: "clinique gérontopsychiatrique de Rochebrune", location: "France" },
    { kind: :education, starts_on: Date.new( 2015, 9 ), ends_on: Date.new( 2018, 11 ), title: "licence de sciences humaines et sociales mention psychologie", organization: "université Paris-Descartes (Paris-V)", location: "France" },
    { kind: :work, starts_on: Date.new( 2015, 8 ), ends_on: Date.new( 2016, 1 ), title: "web designer", organization: "Les ailes d’Horus", location: "France" },
    { kind: :education, starts_on: Date.new( 2014, 11 ), ends_on: Date.new( 2015, 4 ), title: "6 months of projects towards the certificat d’architecte en technologies numériques", organization: "42", location: "France" },
    { kind: :education, starts_on: Date.new( 2014, 9 ), ends_on: Date.new( 2014, 9 ), title: "piscine", organization: "42", location: "France" },
    { kind: :work, starts_on: Date.new( 2014, 7 ), ends_on: Date.new( 2014, 7 ), title: "waiter and KP", organization: "RIE Energy Park", location: "France" },
    { kind: :work, starts_on: Date.new( 2014, 2 ), ends_on: Date.new( 2014, 2 ), title: "web developer stagiaire", organization: "subOceana", location: "France" },
    { kind: :education, starts_on: Date.new( 2013, 7 ), ends_on: Date.new( 2015, 7 ), title: "baccalauréat général en série S spécialité physique-chimie", organization: "ministère de l’Éducation nationale", location: "France" },
    # the two births are no stretch of lived time: each carries the words the page shows in place of a date, and the later one where the years those words cover end, for what follows to be counted from there
    { kind: :birth, date_label: "nineties", date_label_ends_on: Date.new( 1999, 12 ), title: "birth", location: "France" },
    { kind: :birth, date_label: "countless cycles of entropy ago", title: "probable former life", location: "probable former world" }
    # ].freeze
  ].map { |entry| Entry.new( **entry ) }.freeze

  # each list in the order the page shows it. A badge's address is shields.io's, its words rewritten into the visitor's language where the site has them (badge_of); what has no badge is written out
  LISTS = {
    "languages" => [
      [ "US English", "https://img.shields.io/badge/-US%20English-000?logo=mcdonalds&logoColor=FFBB0E" ],
      [ "FR French", "https://img.shields.io/badge/-FR%20French-FFF?logo=carrefour&logoColor=254F9B" ],
      [ "DE German", "https://img.shields.io/badge/-DE%20German-7F7F7F?logo=volkswagen&logoColor=293043" ]
    ],
    "programming_languages" => [
      [ "C++", "https://img.shields.io/badge/-C++-649AD2?style=flat&logo=cplusplus&logoColor=004482" ],
      [ "C", "https://img.shields.io/badge/-C-1B75B3?logo=c&logoColor=A8B9CC" ],
      [ "Makefile", "https://img.shields.io/badge/-Makefile-848484?logo=cmake&logoColor=D2D2D2" ],
      [ "*SH Script", "https://img.shields.io/badge/-*SH%20Script-283037?logo=gnubash&logoColor=4DA825" ],
      [ "Ruby", "https://img.shields.io/badge/-Ruby-820C02?logo=ruby&logoColor=DE3F24" ],
      [ "Python", "https://img.shields.io/badge/-Python-5A9FD4?logo=python&logoColor=FFE873" ],
      [ "JavaScript", "https://img.shields.io/badge/-JavaScript-F0DB4F?logo=javascript&color=323330" ],
      [ "SQL", "https://img.shields.io/badge/-SQL-FFF?style=flat&logo=mysql&logoColor=00758F" ],
      [ "HTML", "https://img.shields.io/badge/HTML-E44D26?logo=HTML5&logoColor=EBEBEB" ],
      [ "CSS", "https://img.shields.io/badge/CSS-2965F1?logo=CSS3&logoColor=FFF" ],
      [ "R", "https://img.shields.io/badge/-R-ACADB2?logo=r&logoColor=1F65B8" ],
      [ "MATLAB", "https://img.shields.io/badge/-MATLAB-49C3C3?logo=octave&logoColor=E86E05" ],
      [ "Wolfram Language", "https://img.shields.io/badge/-Wolfram%20Language-000?logo=wolframlanguage&logoColor=D10" ]
    ],
    "frameworks" => [
      [ "Ruby on Rails", "https://img.shields.io/badge/-Ruby%20on%20Rails-D30001?style=flat&logo=rubyonrails&logoColor=F0E7E9" ]
    ],
    "software_development_software" => [
      [ "Git", "https://img.shields.io/badge/-Git-362701?style=flat&logo=git&logoColor=F03C2E" ],
      [ "Docker", "https://img.shields.io/badge/-Docker-FFFFFF?style=flat&logo=docker&logoColor=2497ED" ],
      [ "SQLite", "https://img.shields.io/badge/-SQLite-003B57?style=flat&logo=sqlite&logoColor=0F80CC" ]
    ],
    "operating_systems" => [
      [ "macOS", "https://img.shields.io/badge/-macOS-FFFFFF?style=flat&logo=apple&logoColor=A7A9AC" ],
      [ "Linux", "https://img.shields.io/badge/-Linux-0094FF?style=flat&logo=linux&logoColor=003778" ],
      [ "Android", "https://img.shields.io/badge/-Android-FFFFFF?style=flat&logo=android&logoColor=3DDC84" ]
    ],
    "licenses" => [
      [ "🇪🇺🇫🇷 A (unrestricted motorcycles)" ],
      [ "🇪🇺🇫🇷 B (automatic car)" ]
    ],
    "degrees" => [
      [ "🇫🇷 certificat de compétences de citoyen de sécurité civile (PSC1)" ],
      # [ "🇫🇷 diplôme du baccalauréat général en série S spécialité mathématiques" ],   (Karl, 2026-12-23: "Remove this one.")
      [ "🇪🇺🇫🇷 diplôme national de licence de SHS mention psychologie" ],
      [ "🇫🇷 diplôme du baccalauréat général en série S spécialité physique-chimie" ]
    ]
  }.freeze

  # the entries as the timeline's own model reads them, made anew at each reading and never saved
  # def self.milestones
  #   TIMELINE.map { |entry| Milestone.new( entry ) }
  # end
  def self.milestones
    sorted( TIMELINE ).map { |entry| Milestone.new( entry.to_h ) }
  end

  # the last begun first, as the database sorted them before they were written here, and two begun together as they are written
  def self.sorted( entries )
    entries.each_with_index.sort_by { |entry, i| [ -entry.began_on.jd, i ] }.map( &:first )
  end

  def self.skills_by_category
    LISTS.transform_values { |items| items.map { |name, badge_url| Item.new( name, badge_url ) } }
  end
end

#	resume.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
