import { Controller } from "@hotwired/stimulus"

// Opens a button's bubble while it is pointed at, or reached by the keyboard, and closes it after. The bubble itself, popover="hint", is the browsers' own, and so is its place, by an anchor (switches.css); only its opening by the pointer isn't in the standard yet
export default class extends Controller {
	static values = { target: String }

	connect()
	{
		this.hint = document.getElementById( this.targetValue )
		this.open = this.open.bind( this )
		this.close = this.close.bind( this )
		this.element.addEventListener( "pointerenter", this.open )
		this.element.addEventListener( "focus", this.open )
		this.element.addEventListener( "pointerleave", this.close )
		this.element.addEventListener( "blur", this.close )
	}

	disconnect()
	{
		this.element.removeEventListener( "pointerenter", this.open )
		this.element.removeEventListener( "focus", this.open )
		this.element.removeEventListener( "pointerleave", this.close )
		this.element.removeEventListener( "blur", this.close )
	}

	open( event )
	{
		// a click gives the button the focus too, and isn't a question
		if ( event.type === "focus" && !this.element.matches( ":focus-visible" ) )
			return
		if ( !this.hint.matches( ":popover-open" ) )
			this.hint.showPopover()
	}

	close()
	{
		if ( this.hint.matches( ":popover-open" ) )
			this.hint.hidePopover()
	}
}

//	hint_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
