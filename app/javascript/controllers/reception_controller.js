import { Controller } from "@hotwired/stimulus"

// Sends the files as soon as they are picked, with what the server can't know by itself: when each was last changed, the time zone they were written in, and the digest of each, which the server compares with that of what it received
export default class extends Controller {
	static targets = [ "files", "details", "timeZone" ]

	async receive( event )
	{
		var files = [ ...this.filesTarget.files ]
		var details = []
		var i

		if ( event.target !== this.filesTarget || files.length === 0 )
			return
		this.timeZoneTarget.value = Intl.DateTimeFormat().resolvedOptions().timeZone
		for ( i = 0; i < files.length; i++ )
			details[ i ] = { written_at: files[ i ].lastModified, sha256: await this.digest( files[ i ] ) }
		this.detailsTarget.value = JSON.stringify( details )
		this.element.requestSubmit()
	}

	async digest( file )
	{
		var bytes = new Uint8Array( await crypto.subtle.digest( "SHA-256", await file.arrayBuffer() ) )

		return ( [ ...bytes ].map( ( byte ) => byte.toString( 16 ).padStart( 2, "0" ) ).join( "" ) )
	}
}

//	reception_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
