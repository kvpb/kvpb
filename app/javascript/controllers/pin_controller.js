import { Controller } from "@hotwired/stimulus"

// A pin in Karl's hand, in the back end: where the map is clicked, the pin of the form that is open is stuck in, and the form is told where. One that isn't saved goes back where it was, or away, when another form comes
export default class extends Controller
{
	static targets = [ "new", "spot" ]

	stick( event )
	{
		var former
		var pin

		if ( !this.hasSpotTarget )
			return
		former = document.getElementById( this.spotTarget.closest( "[data-mark]" ).dataset.mark )
		if ( this.stuck?.isConnected )
			former = this.stuck
		else
			this.before = former
		pin = ( former || this.newTarget.content.firstElementChild ).cloneNode( true )
		pin.removeAttribute( "href" ) // it leads nowhere until it is saved
		pin.style.setProperty( "--x", event.detail.x )
		pin.style.setProperty( "--y", event.detail.y )
		pin.style.setProperty( "--front", Math.round( event.detail.y * 1e9 ) )
		if ( former )
			former.replaceWith( pin )
		else
			document.getElementById( "map_marks" ).append( pin )
		this.stuck = pin
		this.spotTarget.value = this.spot = `${ event.detail.latitude.toFixed( 6 ) }, ${ event.detail.longitude.toFixed( 6 ) }`
		this.quiver( pin.querySelector( ".pin" ) )
	}

	// a needle stuck in a board quivers around its point, 9 times a second, less and less
	quiver( pin )
	{
		var swings = Array.from( { length: 61 }, ( _, i ) => ( { rotate: `${ ( 14 * Math.exp( -i / 13 ) * Math.cos( 2 * Math.PI * 9 * i / 100 ) ).toFixed( 3 ) }deg` } ) )

		if ( !matchMedia( "( prefers-reduced-motion: reduce )" ).matches )
			pin.animate( swings, 600 )
	}

	leave( event )
	{
		if ( event.target.id !== "map_place" || !this.stuck?.isConnected )
			return
		// the same form, come back for something to be corrected: its pin stays, and so does the map
		if ( this.hasSpotTarget && this.spotTarget.value === this.spot )
		{
			event.stopPropagation()
			return
		}
		if ( this.before )
		{
			this.before.classList.remove( "open" )
			this.stuck.replaceWith( this.before )
		}
		else
			this.stuck.remove()
		this.stuck = null
	}
}

//	pin_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
