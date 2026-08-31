import { Controller } from "@hotwired/stimulus"

// Copies a text shown in a field. Without a clipboard to write to, the button never shows, and the field is selected at once to be copied by hand
export default class extends Controller {
	static targets = [ "text", "button" ]

	connect()
	{
		this.buttonTarget.hidden = !navigator.clipboard
	}

	select()
	{
		this.textTarget.select()
	}

	// refused, it is left selected, to be copied by hand
	async copy()
	{
		this.textTarget.select()
		await navigator.clipboard.writeText( this.textTarget.value ).catch( () => {} )
	}
}

//	copy_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
