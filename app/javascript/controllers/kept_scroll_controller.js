import { Controller } from "@hotwired/stimulus"

// Keeps how far down a list is that is scrolled in a page that stands still, as the map's is: a page that is reloaded, or gone back to, has its list where it was left, which no browser sees to. It is one for all the addresses of a page: to open one of the map's places, or to go
// back from it, leaves the list where it is. The navigation saw to that as long as the map had a drawer (nav_drawer_controller.js). A page that has several gives each its name, and one that comes later, with a place that is opened, begins at its top
let reloaded = ( performance.getEntriesByType( "navigation" )[ 0 ] || {} ).type === "reload"
let returned = false
document.addEventListener( "turbo:visit", ( event ) =>
{
	reloaded = false
	returned = event.detail.action === "restore"
} )
document.addEventListener( "turbo:before-frame-render", () =>
{
	reloaded = false
	returned = false
} )

export default class extends Controller {
	static values = { name: String }

	connect()
	{
		if ( reloaded || returned )
			this.element.scrollTop = this.kept()
		this.keep()
	}

	keep()
	{
		try
		{
			sessionStorage.setItem( this.name(), this.element.scrollTop )
		}
		catch ( error ) {} // a browser that keeps nothing
	}

	kept()
	{
		try
		{
			return Number( sessionStorage.getItem( this.name() ) )
		}
		catch ( error )
		{
			return 0
		}
	}

	name()
	{
		return "list:" + location.pathname + ( this.nameValue && "#" + this.nameValue )
	}
}

//	kept_scroll_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
