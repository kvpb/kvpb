import { Controller } from "@hotwired/stimulus"

// The switch beside the light switch: it only says on the page that it is on, data-dyslexic or data-colorblind, and the stylesheet of the part does the rest
export default class extends Controller {
	static values = { name: String, memory: String }

	connect()
	{
		this.show( this.stored() === "on" )
	}

	toggle()
	{
		var on = this.element.getAttribute( "aria-checked" ) !== "true"

		this.show( on )
		try {
			this.storage().setItem( this.nameValue, on ? "on" : "off" )
		} catch ( error ) {}
	}

	show( on )
	{
		document.documentElement.toggleAttribute( `data-${ this.nameValue }`, on )
		this.element.setAttribute( "aria-checked", on )
	}

	storage()
	{
		return ( this.memoryValue === "kept" ? localStorage : sessionStorage )
	}

	stored()
	{
		try {
			return this.storage().getItem( this.nameValue )
		} catch ( error ) {
			return null
		}
	}
}

//	second_switch_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
