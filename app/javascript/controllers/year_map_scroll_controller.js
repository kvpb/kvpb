import { Controller } from "@hotwired/stimulus"

// Brings the square of the page being shown into view in a map that scrolls — the one in the navigation, which is only as
// tall as the room the navigation has to spare, and which every page it is shown on starts again at the top of
export default class extends Controller {
	connect() {
		const current = this.element.querySelector( "[aria-current='true']" )
		if ( !current ) return

		const offset = current.getBoundingClientRect().top - this.element.getBoundingClientRect().top
		this.element.scrollTop += offset - ( this.element.clientHeight - current.offsetHeight ) / 2
	}
}

//	year_map_scroll_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
