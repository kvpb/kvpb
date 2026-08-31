import { Controller } from "@hotwired/stimulus"
import { separate } from "color_blindness"

const NAMES = [ "text", "comment", "constant", "entity", "keyword", "string", "variable", "regexp" ]
const GROUNDS = [ "--code_added", "--code_removed" ] // the lines of a change, besides the page itself

// The colors of the code while the switch for colorblind visitors is on, worked out here from the theme's own, for the kind of screen there is, instead of beforehand in code.css. What was worked out is kept for the session
export default class extends Controller {
	connect()
	{
		this.observer = new MutationObserver( () => this.color() )
		this.observer.observe( document.documentElement, { attributes: true, attributeFilter: [ "data-colorblind", "data-theme" ] } )
		this.color()
	}

	disconnect()
	{
		this.observer.disconnect()
		this.clear()
	}

	async color()
	{
		var root = document.documentElement
		var theme
		var moved
		var name

		this.clear()
		if ( !root.hasAttribute( "data-colorblind" ) )
			return
		theme = this.theme()
		moved = await this.colors( theme )
		if ( !this.element.isConnected || !root.hasAttribute( "data-colorblind" ) || theme.key !== this.theme().key ) // it was day, and it is night
			return
		for ( name in moved )
			root.style.setProperty( `--code_${ name }`, `rgba( ${ moved[ name ].join( ", " ) }, 1 )` )
		for ( name in moved ) // a tag is of another one's color
			if ( String( theme.tag ) === String( theme.colors[ name ] ) )
				root.style.setProperty( "--code_tag", `rgba( ${ moved[ name ].join( ", " ) }, 1 )` )
	}

	clear()
	{
		for ( const name of [ ...NAMES, "tag" ] )
			document.documentElement.style.removeProperty( `--code_${ name }` )
	}

	theme()
	{
		var style = getComputedStyle( document.documentElement )
		var read = ( name ) => style.getPropertyValue( name ).match( /[\d.]+/g ).map( Number )
		var page = read( "--color-bg" ).slice( 0, 3 )
		var theme = {
			colors: Object.fromEntries( NAMES.map( ( name ) => [ name, read( `--code_${ name }` ).slice( 0, 3 ) ] ) ),
			grounds: [ page, ...GROUNDS.map( ( name ) => read( name ) ).map( ( color ) => page.map( ( value, i ) => Math.round( value + ( color[ 3 ] ?? 1 ) * ( color[ i ] - value ) ) ) ) ],
			screen: matchMedia( "( color-gamut: p3 )" ).matches ? "wide" : "ordinary",
			tag: read( "--code_tag" ).slice( 0, 3 )
		}

		theme.key = `colorblind ${ JSON.stringify( [ theme.colors, theme.grounds, theme.screen ] ) }`
		return ( theme )
	}

	async colors( theme )
	{
		var kept
		var moved

		try {
			kept = sessionStorage.getItem( theme.key )
		} catch ( error ) {}
		if ( kept )
			return ( JSON.parse( kept ) )
		moved = await separate( theme.colors, theme.grounds, theme.screen )
		try {
			sessionStorage.setItem( theme.key, JSON.stringify( moved ) )
		} catch ( error ) {}
		return ( moved )
	}
}

//	color_blindness_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
