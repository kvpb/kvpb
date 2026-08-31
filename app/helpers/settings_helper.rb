module SettingsHelper
  # Every one of Setting::CHOICES in words, for the page of the back end they are picked on
  CHOICE_LABELS = {
    journal_format: [ "Paper of the journal", { "eight" => "eight columns, as in the twentieth century", "seven" => "seven columns, as from 1861", "six" => "six columns, as in 1851", "modern" => "six columns in rectangles, as since 1976", "today" => "five columns in rectangles, as inside the paper today", "random" => "one of them, drawn at each load" } ],
    journal_width: [ "Window wider than the paper", { "fixed" => "the margins grow", "widen" => "the columns grow", "more" => "there are more columns" } ],
    journal_text: [ "Articles in the paper", { "beginning" => "their beginning", "whole" => "whole" } ],
    journal_order: [ "Order of the paper", { "latest" => "the latest first", "hand" => "by the place given to each" } ],
    journal_older: [ "Older articles", { "pages" => "ten by ten", "years" => "by year" } ],
    journal_bar: [ "Labels of the journal’s bar", { "straight" => "straight", "sloped" => "hanging, at -45 degrees" } ],
    journal_news: [ "News under the journal’s bar", { "none" => "none", "still" => "the latest titles", "running" => "the latest titles, running" } ],
    journal_text_file: [ "A .txt file is read as", { "markdown" => "Markdown", "raw" => "raw text" } ],
    files_log: [ "Log of the files", { "kept" => "kept whole", "pruned" => "without the files deleted since" } ],
    code_list: [ "List of the repositories", { "lines" => "a line each", "cards" => "a card each" } ],
    code_dates: [ "Dates in the code", { "ago" => "how long ago, as on GitHub", "date" => "the day" } ],
    code_forks: [ "Repositories forked from someone else’s", { "hidden" => "left out of the list", "shown" => "in the list, with whose they are, as on GitHub" } ],
    code_long_lines: [ "Long lines of code", { "wrap" => "go on under themselves", "scroll" => "are moved sideways in their box, as on GitHub" } ],
    code_colorblind: [ "Colors of the code for colorblind visitors", { "precalculated" => "worked out beforehand", "live" => "worked out by the browser, for the kind of screen it has" } ],
    code_rain: [ "Characters falling behind the code", { "faint" => "faint", "strong" => "strong", "none" => "none" } ],
    code_rain_glyphs: [ "What falls behind the code", { "katakana" => "katakana and digits, as in the film", "code" => "the characters of code" } ],
    map_ground: [ "Ground of the map", { "drawing" => "the land, drawn in the colors of the site", "streets" => "the streets, by OpenStreetMap", "satellite" => "pictures of satellites, by NASA" } ],
    map_gallery: [ "Places of the gallery’s photographs", { "shown" => "on the map", "hidden" => "on the back end’s map alone" } ],
    map_names: [ "Names of countries and cities on the land and the pictures", { "hidden" => "none, but those of the places", "shown" => "in English" } ],
    map_switch: [ "Second switch of the map", { "none" => "none", "colorblind" => "for colorblind visitors" } ],
    dyslexic_typeface: [ "Typeface for dyslexic readers", { "arial" => "Arial, spaced out", "opendyslexic" => "OpenDyslexic, spaced out" } ],
    switch_colors: [ "Colors of the second switch", { "inverted" => "inverted", "same" => "the light switch’s" } ],
    dyslexic_icon: [ "Icon of the switch for dyslexic readers", { "letters" => "“Aa”", "mirror" => "“d” and “b”" } ],
    colorblind_icon: [ "Icon of the switch for colorblind visitors", { "cones" => "three circles, one of them empty", "halves" => "a circle in two halves" } ],
    switch_memory: [ "The second switch is remembered", { "session" => "for the session, as the light switch is", "kept" => "from one visit to the next" } ],
    announcements: [ "What runs behind the parts", { "names" => "Karl’s names, as behind the front page", "part" => "the part’s own name, in every language of the site" } ],
    cursor_shapes: [ "Cursor that flies to the light switch when the menu shuts", { "same" => "the arrow of macOS on every system", "system" => "the arrow of the visitor’s system" } ]
  }.freeze

  # and every one of Setting::CODE_PIECES
  CODE_PIECE_LABELS = {
    "description" => "the repository’s description", "activity" => "a year of commits, drawn, in the list", "languages" => "the languages", "license" => "the license", "clone" => "the address to clone",
    "archives" => "the archives, .zip and .tar.gz", "history" => "the commits", "branches" => "the branches", "tags" => "the tags", "contributors" => "the contributors", "search" => "the search in a repository",
    "last_commit" => "the last commit, above the files", "ages" => "how old each file is", "messages" => "the last commit of each file", "blame" => "blame", "raw" => "the raw file", "github" => "the same repository on GitHub"
  }.freeze
end

#	settings_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
