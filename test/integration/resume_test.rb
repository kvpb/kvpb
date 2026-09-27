require "test_helper"

# the timeline and the lists of the page about Karl, written in the code (app/models/resume.rb)
class ResumeTest < ActionDispatch::IntegrationTest
  test "the timeline is the written one, the most recent first, the stretches nothing covers filled in" do
    get root_path

    assert_equal [ "August 2024", "from September 2023 to now", "from July 2023 to August 2023", "from July 2022 to June 2023", "from January 2021 to June 2022", "from September 2020 to December 2020",
                   "August 2020", "from January 2020 to July 2020", "from September 2019 to December 2019", "from December 2018 to August 2019", "from February 2018 to April 2018",
                   "from September 2015 to November 2018", "from August 2015 to January 2016", "from November 2014 to April 2015", "September 2014", "July 2014", "February 2014",
                   "from July 2013 to July 2015", "from January 2000 to June 2013", "nineties", "countless cycles of entropy ago" ],
                 css_select( "p.timeline_dates" ).map { |dates| dates.text.tr( "\u00A0", " " ) }
    assert_select "li.timeline_entry_filler h3", count: 5, text: "It’s a secret to everybody."
    # assert_select "li.timeline_entry:first-child h3.timeline_title", text: "certificat de compétences de citoyen de sécurité civile (PSC1)"
    assert_select "li.timeline_entry:first-child h3.timeline_title", text: "formation de prévention et secours civiques de niveau 1 (PSC1)"
  end

  test "the first-aid course is in the timeline, its certificate among the degrees" do
    get root_path

    assert_select "div.skills_group li", text: "🇫🇷 certificat de compétences de citoyen de sécurité civile (PSC1)", count: 1
    assert_select "div.skills_group li", text: /spécialité mathématiques/, count: 0
    assert_select "div.skills_group li", text: /spécialité physique-chimie/, count: 1
  end

  test "neither table is read any more" do
    Milestone.create!( title: "Written nowhere", organization: "Org", starts_on: Date.new( 2025, 1, 1 ), kind: :work )
    Skill.create!( name: "Written nowhere either", category: :languages )

    get root_path

    assert_not_includes response.body, "Written nowhere"
  end

  test "whatever the order they are written in, the milestones are sorted by their own dates, the births last" do
    shown = Resume.milestones.map( &:title )
    20.times { assert_equal shown, Resume.sorted( Resume::TIMELINE.shuffle ).map( &:title ) }
    assert_equal [ "birth", "probable former life" ], shown.last( 2 )
    late = Resume::Entry.new( kind: :work, starts_on: Date.new( 2025, 1 ), title: "late" )
    early = Resume::Entry.new( kind: :work, starts_on: Date.new( 2014, 8 ), title: "early" )
    sorted = Resume.sorted( [ early, *Resume::TIMELINE, late ] ).map( &:title )
    assert_equal "late", sorted.first
    assert_equal [ "piscine", "early", "waiter and KP" ], sorted[ sorted.index( "early" ) - 1, 3 ]
    assert_raises( ArgumentError ) { Resume::Entry.new( kind: :work, begins_on: Date.new( 2025, 1 ) ) }
  end

  # test "a written date is a month and nothing finer, this code being public, and the entries are in the order the gaps are counted in" do
  test "a written date is a month and nothing finer, this code being public" do
    Resume::TIMELINE.each do |entry|
      # entry.values_at( :starts_on, :ends_on, :date_label_ends_on ).compact.each { |date| assert_equal 1, date.day, entry[ :title ] }
      [ entry.starts_on, entry.ends_on, entry.date_label_ends_on ].compact.each { |date| assert_equal 1, date.day, entry.title }
    end
    # assert Resume::TIMELINE.none? { |entry| entry[ :kind ] == :birth && entry.key?( :starts_on ) }
    assert Resume::TIMELINE.none? { |entry| entry.kind == :birth && entry.starts_on }
    # starts = Resume::TIMELINE.filter_map { |entry| entry[ :starts_on ] }
    # assert_equal starts.sort.reverse, starts
  end

  test "every list written is one the page shows" do
    assert_empty Resume::LISTS.keys - Skill::DISPLAYED_CATEGORIES
  end
end

#	resume_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
