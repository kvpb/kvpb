import { Controller } from "@hotwired/stimulus"

// The French title is said in the poetic inversion of literary prose, "de Karl la galerie" (Karl, 2026-12-22), the word mark standing among its words: at the top of the page it stands aside to the right of the
// "de" (style.css). The word mark is fixed and the title is not: once the page is scrolled far enough for the "de" to have gone above it, the word mark slides back to its corner, and aside again when the "de"
// comes back. This says which of the two it is, by french_title_gone on the body
export default class extends Controller {
	connect() {
		this.follow = () => this.place()
		window.addEventListener( "scroll", this.follow, { passive: true } )
		window.addEventListener( "resize", this.follow )
		// the header shrinks with the word mark, and grows again with it
		this.observer = new ResizeObserver( this.follow )
		this.observer.observe( this.element )
		this.place()
	}

	disconnect() {
		window.removeEventListener( "scroll", this.follow )
		window.removeEventListener( "resize", this.follow )
		this.observer.disconnect()
		document.body.classList.remove( "french_title_gone" )
	}

	place() {
		const preposition = this.element.querySelector( "#section_preposition" )
		const wordmark = document.querySelector( "#nav_wrapper #wordmark" )
		if ( !preposition || !wordmark ) return
		// the scroll at which the "de" has gone above the word mark: its bottom in the page, less the word mark's top in the window, where it is fixed
		const clear = preposition.getBoundingClientRect().bottom + window.scrollY - wordmark.getBoundingClientRect().top
		document.body.classList.toggle( "french_title_gone", window.scrollY >= clear )
	}
}

//	header_inversion_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
