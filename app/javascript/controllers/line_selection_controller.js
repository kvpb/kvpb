import { Controller } from "@hotwired/stimulus"

// The lines the address names, #L10 or #L10-L20, are the ones selected, as on GitHub: a click on a number selects a line, another with Shift all those up to it
export default class extends Controller {
	connect()
	{
		this.show = this.show.bind( this )
		window.addEventListener( "hashchange", this.show )
		if ( this.show() && location.hash.includes( "-" ) )
			this.line( this.first ).scrollIntoView( { block: "center" } )
	}

	disconnect()
	{
		window.removeEventListener( "hashchange", this.show )
	}

	choose( event )
	{
		var number = Number( event.currentTarget.dataset.line )
		var lines

		event.preventDefault()
		if ( event.shiftKey && this.first )
			lines = [ Math.min( this.first, number ), Math.max( this.first, number ) ]
		else
			lines = [ number, number ]
		history.replaceState( history.state, "", `#L${ lines[ 0 ] }${ lines[ 0 ] < lines[ 1 ] ? `-L${ lines[ 1 ] }` : "" }` )
		this.show()
		this.first = event.shiftKey ? this.first : number // the line the next one is counted from, above or below
	}

	show()
	{
		var match = location.hash.match( /^#L(\d+)(?:-L(\d+))?$/ )
		var last
		var i

		this.element.querySelectorAll( ".selected" ).forEach( ( line ) => line.classList.remove( "selected" ) )
		if ( !match || !this.line( match[ 1 ] ) )
			return ( false )
		this.first = Number( match[ 1 ] )
		last = Number( match[ 2 ] || match[ 1 ] )
		for ( i = this.first; i <= last && this.line( i ); i++ )
			this.line( i ).classList.add( "selected" )
		return ( true )
	}

	line( number )
	{
		return ( document.getElementById( `L${ number }` ) )
	}
}

//	line_selection_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
