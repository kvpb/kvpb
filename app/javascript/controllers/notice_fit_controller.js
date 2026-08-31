import { Controller } from "@hotwired/stimulus"

// The line of Karl's name in the notice of copyright, condensed so that it spans what the longest of the lines under it does — the German one, as the notice stands in three languages, one of them being all there is to be kept some day — and set where that one begins.
// By the ink of the letters, as the eye reads the line, and not by the boxes they are set in, whose sides are bearings that differ from one line to the next: what a canvas measures of the text as it is set — kerning, spacing and case taken — at
// a size large enough that nothing is rounded to the pixel, and divided down. The box of the line is given the width of the longest line's own, so that the notice is no wider than its widest line; the letters overflow it, and are condensed from its left
//
// The period that ends the longest line is no part of what the line of the name spans (Karl, 2026-12-25: "I wanted the first line of this variant of the copyright notice to span the width of the longest of the three other lines minus the period."):
// the two lines end on the same letter's edge, the N of BERTIN over the N of VORBEHALTEN, and the period hangs past them
const SIZE = 64

export default class extends Controller {
	connect() {
		this.fit()
		this.again = () => this.fit()
		if ( document.fonts ) {
			document.fonts.addEventListener( "loadingdone", this.again )
			document.fonts.ready.then( this.again )
		}
	}

	disconnect() {
		if ( this.again && document.fonts ) document.fonts.removeEventListener( "loadingdone", this.again )
		const name = this.element.firstElementChild
		if ( name ) {
			name.style.removeProperty( "width" )
			name.style.removeProperty( "transform" )
		}
	}

	fit() {
		const [ name, ...lines ] = [ ...this.element.children ]
		if ( !name || !lines.length ) return
		const context = ( this.canvas ||= document.createElement( "canvas" ) ).getContext( "2d" )
		if ( !( "letterSpacing" in context ) ) return
		const mine = this.ink( context, name )
		const theirs = lines.map( ( line ) => this.ink( context, line ) ).reduce( ( longest, line ) => line.width > longest.width ? line : longest )
		if ( !( mine.width > 0 && theirs.width > 0 ) ) return
		const scale = theirs.width / mine.width
		name.style.width = `${ theirs.advance }px`
		name.style.transform = `translateX( ${ theirs.left - mine.left * scale }px ) scaleX( ${ scale } )`
	}

	// where the ink of a line begins and ends, but for the period at its end, from the left of its box, and how far its text goes: all at the size it is set, taken from a measure at SIZE times it
	ink( context, line ) {
		const style = getComputedStyle( line )
		const size = parseFloat( style.fontSize ) * SIZE
		context.font = `${ style.fontStyle } ${ style.fontWeight } ${ size }px ${ style.fontFamily }`
		context.letterSpacing = style.letterSpacing === "normal" ? "0px" : `${ parseFloat( style.letterSpacing ) * SIZE }px`
		context.textAlign = "left"
		// const text = line.textContent.trim()
		const text = line.textContent.trim().replace( /\.$/, "" )
		const metrics = context.measureText( style.textTransform === "uppercase" ? text.toUpperCase() : text )
		const left = -metrics.actualBoundingBoxLeft / SIZE
		const right = metrics.actualBoundingBoxRight / SIZE
		return { left, width: right - left, advance: metrics.width / SIZE }
	}
}

//	notice_fit_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
