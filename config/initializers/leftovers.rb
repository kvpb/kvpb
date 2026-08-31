# Be sure to restart your server when you modify this file.

# `kvpb` adds files to the source the site is built from on the server, and never takes any out of it. The model of the translations that were dropped is still there, and stops the site from starting since Language is a class of the code part. It isn't loaded
Rails.autoloaders.main.ignore( Rails.root.join( "app/models/translation.rb" ), Rails.root.join( "app/models/concerns/translatable.rb" ), Rails.root.join( "app/controllers/translations_controller.rb" ) )

#	leftovers.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
