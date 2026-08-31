# The name of a license, by the sentences only it has
class License
  SENTENCES = [
    [ "MIT", /permission is hereby granted, free of charge, to any person obtaining a copy/ ],
    [ "ISC", /permission to use, copy, modify,? and\/?(?:or)? distribute this software for any purpose/ ],
    [ "HPND", /permission to use, copy, modify,? and distribute this software and its documentation/ ],
    [ "BSD, 3 clauses", /redistribution and use in source and binary forms.*(?:endorse or promote products derived)/m ],
    [ "BSD, 2 clauses", /redistribution and use in source and binary forms/ ],
    [ "Apache 2.0", /apache license\s+version 2\.0/ ],
    [ "GNU AGPL 3", /gnu affero general public license\s+version 3/ ],
    [ "GNU LGPL 3", /gnu lesser general public license\s+version 3/ ],
    [ "GNU GPL 3", /gnu general public license\s+version 3/ ],
    [ "GNU GPL 2", /gnu general public license\s+version 2/ ],
    [ "MPL 2.0", /mozilla public license version 2\.0/ ],
    [ "Unlicense", /this is free and unencumbered software released into the public domain/ ],
    [ "CC0 1.0", /cc0 1\.0 universal/ ]
  ].freeze

  def self.name_of( text )
    words = text.downcase.gsub( /[ \t]*\n[ \t]*/, " " ).squeeze( " " )
    SENTENCES.find { |_, sentence| words.match?( sentence ) }&.first
  end
end

#	license.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
