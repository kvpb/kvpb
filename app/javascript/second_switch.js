// What the second switch was last set to, told before the page is first drawn, as daylight.js does for the light switch. It is remembered for the session, or for good, as the back end says
( function( script )
{
	var name = script.dataset.name

	try {
		if ( ( script.dataset.memory === "kept" ? localStorage : sessionStorage ).getItem( name ) === "on" )
			document.documentElement.setAttribute( `data-${ name }`, "" )
	} catch ( error ) {}
} )( document.currentScript )

//	second_switch.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
