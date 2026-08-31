# Be sure to restart your server when you modify this file.

# The places of the gallery's photographs are fetched as soon as the site runs, not at the next hour alone (config/recurring.yml), so that the map opens by itself within minutes of a new version
SolidQueue.on_start { FetchPlacesJob.perform_later }

# `kvpb` takes the former container down at once, whatever it was doing, and what it held was held for five minutes more, a former fetching of the places first of all, which the next one waited for. There is one container at a time: what any other one held is given up as soon as this one runs
SolidQueue.on_start { SolidQueue::Process.where.not( hostname: Socket.gethostname ).find_each( &:prune ) }

#	places.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
