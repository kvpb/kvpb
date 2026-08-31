module SettingsHelper
  # Every one of Setting::CHOICES in words, for the page of the back end they are picked on
  CHOICE_LABELS = {
    files_log: [ "Log of the files", { "kept" => "kept whole", "pruned" => "without the files deleted since" } ],
    dyslexic_typeface: [ "Typeface for dyslexic readers", { "arial" => "Arial, spaced out", "opendyslexic" => "OpenDyslexic, spaced out" } ],
    switch_colors: [ "Colors of the second switch", { "inverted" => "inverted", "same" => "the light switch’s" } ],
    dyslexic_icon: [ "Icon of the switch for dyslexic readers", { "letters" => "“Aa”", "mirror" => "“d” and “b”" } ],
    colorblind_icon: [ "Icon of the switch for colorblind visitors", { "cones" => "three circles, one of them empty", "halves" => "a circle in two halves" } ],
    switch_memory: [ "The second switch is remembered", { "session" => "for the session, as the light switch is", "kept" => "from one visit to the next" } ],
    announcements: [ "What runs behind the parts", { "names" => "Karl’s names, as behind the front page", "part" => "the part’s own name, in every language of the site" } ],
    cursor_shapes: [ "Cursor that flies to the light switch when the menu shuts", { "same" => "the arrow of macOS on every system", "system" => "the arrow of the visitor’s system" } ]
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
