import { Controller } from "@hotwired/stimulus"

// The lines of the header stay each on one line, at all costs (Karl, 2026-12-21), whatever the room the page leaves them. A line is a target of this controller, and its data-plan says how it gives way when there is
// no room for it, as the window is made narrower:
//
//   "part"  the name of a part of the site, in English and in Japanese (the 's and the の, which are not the name, stay): condensed first, its letters set closer by as little as it takes — 1pt at most —, before a new
//           line would be started; then abbreviated, written as the first letter of each of its syllables (the data-short of its text), and condensed again; then cut off, with an ellipsis, as much of it as there is room for
//   "name"  Karl's name, in English, by the forms it is given (data-forms), the second names first: its second names written as initials and the surname whole, as long as that is what there is room for; then the surname's too, every name
//           its initial; then condensed, by 1pt at most; then erased. (Until the evening of 2026-12-21 every name was written as its initial at once.)
//   "name_ja"  the same names in Japanese, which has no initials: the second names erased first, the surname left; then the surname, which is all there is left of the line
//   A second line of a name — Karl's other name, the AKA — follows the first of its language (data-follows names it): its state is always based upon the first's (Karl, 2026-12-21: "Always base the state of the second sub-line upon that
//   of the first"): never in an earlier form than the first is in, nor, in the same form, condensed less, and further only if it does not fit there
//
// Whatever the line is made of, it is told by its own text — the element with data-text, which is the line itself or one inside it — and by data-full, what it says in full, and data-short, what it says abbreviated; an
// abbreviated text is an abbr, which tells what it stands for to whoever points at it and to whoever reads the page aloud, as an erased line is still there for the latter. Measured as the eye sees it, in the window's
// pixels, whatever the header is scaled to (its zoom, with the word mark): the ink of the last letter, which is where its box ends less the letter-spacing that follows it, against the right edge of the header
const CONDENSE_LIMIT = 1
const ELLIPSIS = "…"
const SLACK = 0.5
// The kana of a name that came each in a span of its own, set by what is drawn of it (kana_by_their_ink in application_helper.rb), by what the name says in full: whatever is written of it again, in full, abbreviated or cut
// off, is written with the same ones. Kept for the whole visit, a page that is come back to being shown as it was left, abbreviated maybe
const KANA = new Map()

export default class extends Controller {
	static targets = [ "line" ]

	connect() {
		this.element.querySelectorAll( "[data-text]" ).forEach( ( text ) => {
			const kana = Array.from( text.children )
			if ( kana.length && kana.map( ( one ) => one.textContent ).join( "" ) === text.dataset.full ) KANA.set( text.dataset.full, kana.map( ( one ) => one.cloneNode( true ) ) )
		} )
		this.again = () => this.fitAll()
		this.observer = new ResizeObserver( this.again )
		this.observer.observe( this.element.closest( "main" ) || document.body )
		window.addEventListener( "resize", this.again )
		if ( document.fonts ) {
			document.fonts.addEventListener( "loadingdone", this.again )
			document.fonts.ready.then( this.again )
		}
		this.fitAll()
	}

	disconnect() {
		this.observer.disconnect()
		window.removeEventListener( "resize", this.again )
		if ( document.fonts ) document.fonts.removeEventListener( "loadingdone", this.again )
		this.lineTargets.forEach( ( line ) => this.restore( line ) )
	}

	fitAll() {
		if ( this.busy ) return
		this.busy = true
		this.states = new Map()
		try {
			this.lineTargets.forEach( ( line ) => this.fit( line ) )
		} finally {
			this.busy = false
		}
	}

	fit( line ) {
		const text = this.textOf( line )
		if ( !text ) return
		const full = text.dataset.full
		const short = text.dataset.short
		// the page's own edge, which the header's own may be past, were something else in the page to ask for more room than it has
		const limit = Math.min( this.element.getBoundingClientRect().right, ( this.element.closest( "main" ) || document.body ).getBoundingClientRect().right ) + SLACK
		this.restore( line )

		// the text as it is given, set by the least condensing it needs — if it may be condensed at all: whether it is then on its line, in the room there is. The width is a line of the condensing, so the least is worked out from two measures
		// const settle = ( string, shortened, condensable ) => {
		// 	this.write( text, string, shortened )
		// 	this.condense( line, 0 )
		// 	const wide = this.inkRight( line, text )
		// 	if ( wide <= limit ) return true
		// 	if ( !condensable ) return false
		// 	this.condense( line, CONDENSE_LIMIT )
		// 	const narrow = this.inkRight( line, text )
		// 	if ( narrow > limit ) return false
		// 	const share = wide === narrow ? 1 : ( wide - limit ) / ( wide - narrow )
		// 	this.condense( line, Math.min( CONDENSE_LIMIT, Math.ceil( share * CONDENSE_LIMIT * 100 ) / 100 ) )
		// 	return true
		// }
		// and by no less than the line it follows is, for a line that follows one: minimum, in points
		const settle = ( string, shortened, condensable, minimum = 0 ) => {
			this.write( text, string, shortened )
			this.condense( line, minimum )
			const wide = this.inkRight( line, text )
			if ( wide <= limit ) return true
			if ( !condensable ) return false
			this.condense( line, CONDENSE_LIMIT )
			const narrow = this.inkRight( line, text )
			if ( narrow > limit ) return false
			const share = wide === narrow ? 1 : ( wide - limit ) / ( wide - narrow )
			this.condense( line, Math.min( CONDENSE_LIMIT, Math.ceil( ( minimum + share * ( CONDENSE_LIMIT - minimum ) ) * 100 ) / 100 ) )
			return true
		}

		// if ( line.dataset.plan === "name" ) {
		// 	if ( settle( full, false, false ) ) return
		// 	if ( short && settle( short, true, true ) ) return
		// 	this.restore( line )
		// 	line.classList.add( "erased" )
		// 	return
		// }
		// if ( line.dataset.plan === "name" || line.dataset.plan === "name_ja" ) {
		// 	const forms = this.formsOf( text )
		// 	if ( settle( full, false, false ) ) return
		// 	for ( let at = 0; at < forms.length; at++ ) {
		// 		// only the last of an English name's forms, the initials, is condensed, as there is nothing shorter for it to give way to but erasure
		// 		if ( settle( forms[ at ], true, line.dataset.plan === "name" && at === forms.length - 1 ) ) return
		// 	}
		// 	this.restore( line )
		// 	line.classList.add( "erased" )
		// 	return
		// }
		if ( line.dataset.plan === "name" || line.dataset.plan === "name_ja" ) {
			// a form is a stage: the name in full, then each of its forms, then erased, which is one past the last — a line is in the stage it settles in, and the line that follows it is not in an earlier one
			const forms = this.formsOf( text )
			const stages = [ [ full, false, false ], ...forms.map( ( form, at ) => [ form, true, line.dataset.plan === "name" && at === forms.length - 1 ] ) ]
			const leader = this.leaderOf( line )
			const floor = ( leader && this.states.get( leader ) ) || { stage: 0, condense: 0 }
			for ( let at = floor.stage; at < stages.length; at++ ) {
				// only the last of an English name's forms, the initials, is condensed, as there is nothing shorter for it to give way to but erasure
				if ( settle( ...stages[ at ], at === floor.stage ? floor.condense : 0 ) ) {
					this.states.set( line, { stage: at, condense: this.condensed } )
					return
				}
			}
			this.restore( line )
			line.classList.add( "erased" )
			this.states.set( line, { stage: stages.length, condense: 0 } )
			return
		}
		if ( settle( full, false, true ) ) return
		if ( short && short !== full && settle( short, true, true ) ) return
		this.cut( line, text, short || full, limit )
	}

	// as much of the text as there is room for, and an ellipsis, with the letters at their closest: what is left of it when nothing else was enough
	cut( line, text, string, limit ) {
		this.condense( line, CONDENSE_LIMIT )
		const letters = Array.from( string )
		for ( let kept = letters.length - 1; kept >= 0; kept-- ) {
			this.write( text, letters.slice( 0, kept ).join( "" ) + ELLIPSIS, true )
			if ( this.inkRight( line, text ) <= limit ) return
		}
	}

	// the line as it stands in full, uncondensed, not erased
	restore( line ) {
		const text = this.textOf( line )
		line.classList.remove( "erased" )
		line.style.removeProperty( "--header_condense" )
		if ( text ) this.write( text, text.dataset.full, false )
	}

	formsOf( text ) {
		try {
			const forms = JSON.parse( text.dataset.forms || "[]" )
			return Array.isArray( forms ) ? forms.filter( ( form ) => form ) : []
		} catch ( error ) {
			return []
		}
	}

	textOf( line ) {
		return line.hasAttribute( "data-text" ) ? line : line.querySelector( "[data-text]" )
	}

	letters( text, string ) {
		const kana = KANA.get( text.dataset.full )
		return kana ? Array.from( string ).map( ( letter ) => kana.find( ( one ) => one.textContent === letter )?.cloneNode( true ) || letter ) : [ string ]
	}

	write( text, string, shortened ) {
		const inside = text.firstElementChild
		if ( shortened ) {
			if ( inside && inside.tagName === "ABBR" && inside.textContent === string ) return
			const abbr = document.createElement( "abbr" )
			abbr.title = text.dataset.full
			// abbr.textContent = string
			abbr.append( ...this.letters( text, string ) )
			text.replaceChildren( abbr )
		// } else if ( inside || text.textContent !== string ) {
		// 	text.textContent = string
		} else if ( ( inside && inside.tagName === "ABBR" ) || text.textContent !== string ) {
			text.replaceChildren( ...this.letters( text, string ) )
		}
	}

	condense( line, points ) {
		this.condensed = points
		line.style.setProperty( "--header_condense", `${ points }pt` )
	}

	// the line a line follows, which data-follows names by a class of its own: its state is the floor of this one's
	leaderOf( line ) {
		const name = line.dataset.follows
		return name ? this.lineTargets.find( ( other ) => other !== line && other.classList.contains( name ) ) : null
	}

	// where the line's last letter ends, in the window's pixels: the right of its text, less the letter-spacing that follows the letter, which the box takes in and the eye does not see — a negative spacing makes the ink go past it
	inkRight( line, text ) {
		const range = document.createRange()
		range.selectNodeContents( line )
		const spacing = parseFloat( getComputedStyle( text ).letterSpacing ) || 0
		const zoom = parseFloat( getComputedStyle( this.element ).zoom ) || 1
		return range.getBoundingClientRect().right - spacing * zoom
	}
}

//	header_fit_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
