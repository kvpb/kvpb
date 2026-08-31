import { Controller } from "@hotwired/stimulus"

// "continued" is only said of a story whose text there wasn't room for: what is too much of it overflows sideways, into a column out of sight
export default class extends Controller {
	connect()
	{
		this.text = this.element.closest( ".story" ).querySelector( ".story_columns" )
		this.observer = new ResizeObserver( () => this.look() )
		this.observer.observe( this.text )
	}

	disconnect()
	{
		this.observer.disconnect()
	}

	look()
	{
		this.element.classList.toggle( "over", this.text.scrollWidth <= this.text.clientWidth + 1 )
	}
}

//	continued_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
