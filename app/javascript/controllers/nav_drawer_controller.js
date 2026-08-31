import { Controller } from "@hotwired/stimulus"

// Closes the navigation like a drawer — out of the window, towards its left border — once the page's header has been scrolled out of it. The page grows into the room that
// leaves, to the window's own edges, and the wordmark and the light switch, with its notice of copyright, stay where they are, floating above it, each on a triangle of the
// text fields' own gaussian blur. All this script says is whether the drawer is closed, with a class on the body (and the width of the nav and the height of the two boxes of blur,
// which only the page can measure): the sliding, the growing and the blur are the stylesheet's, one transition of one number (--drawer).
//
// The page is wider, or narrower, by the width of the nav, and everything in it taller or shorter: the window follows its point of view through that (see follow), and is not left looking at something else.
//
// The drawer is open, whatever the header says: at the top of the page and at its bottom, until the page is a little way off it; while the pointer is on the wordmark or on the light switch, and anywhere in the nav
// once it has come out, or the keyboard focus is; as long as the search is open; and after Escape, when it was in, until the page has been scrolled a little further on. Escape is the drawer's own handle: pressed with the drawer
// in, it pulls it out; pressed with it out, it pushes it in, and holds it in — through the top and the bottom of a page, which would have it out, as a page too short to scroll has them both, a single picture, where nothing else could close it —
// until the page itself asks for it closed, or the pointer or the keyboard take it out again. A page that has no
// header, or none of the nav's parts — an error page has a navigation of its own — never has it closed
const ENTER_DELAY = 100
const LEAVE_DELAY = 350
const ESCAPE_DISTANCE = 60
const EDGE = 2
const EDGE_RELEASE = 60
const MARGIN = 19.7734375
const FOLLOW_TIME = 900
const RESTORE_TIME = 3000
const HOLD_FRAMES = 20
const SAVE_DELAY = 150

// only the first body of a document can be a page being reloaded: one that Turbo swaps in later never is
let reloaded = true

export default class extends Controller {
	// whether the page asks for the drawer closed by itself once its header is out of the window, as the back end has set it for the part of the site the page is in: off, in the part about Karl, the drawer is closed by hand, with Escape, and by nothing else
	static values = { closesItself: { type: Boolean, default: true } }

	connect() {
		this.header = document.getElementById( "section_header" )
		this.wrapper = document.getElementById( "nav_wrapper" )
		this.nav = this.wrapper && this.wrapper.querySelector( "nav" )
		this.wordmark = document.getElementById( "wordmark" )
		this.toggle = document.getElementById( "theme_toggle" )
		this.notice = document.getElementById( "copyright_notice_block" )
		const place = this.keptPlace()
		if ( !place || !place.closed ) this.element.classList.remove( "nav_closed", "nav_instant" )
		if ( !this.header || !this.nav || !this.wordmark || !this.toggle ) {
			this.element.classList.remove( "nav_closed", "nav_instant" )
			return
		}

		this.wordmarkLink = this.wordmark.closest( "a" ) || this.wordmark
		this.items = [ ...this.nav.children ].filter( ( child ) => child !== this.wordmarkLink && child !== this.toggle && child !== this.notice )
		this.closed = Boolean( place && place.closed )
		this.items.forEach( ( item ) => { item.inert = this.closed } )
		this.restoring = false
		this.headerGone = false
		this.hovering = false
		this.pinnedAt = null
		// a drawer closed by hand stays closed through a reload where the page does not close it by itself, there being nothing else to close it again
		this.pushedIn = Boolean( place && place.closed ) && !this.closesItselfValue
		this.edgeHeld = false
		this.started = false

		this.makeNegative()
		this.measure()
		// where the letters are inked depends on the fonts they are set in, which may come after the page does
		if ( document.fonts ) {
			this.measureAgain = () => this.measure()
			document.fonts.addEventListener( "loadingdone", this.measureAgain )
			document.fonts.ready.then( this.measureAgain )
		}
		this.resizeObserver = new ResizeObserver( () => this.measure() )
		this.resizeObserver.observe( this.wrapper )
		this.intersectionObserver = new IntersectionObserver( ( entries ) => this.watch( entries ) )
		this.intersectionObserver.observe( this.header )

		this.listeners = [
			[ window, "scroll", () => this.scrolled(), { passive: true } ],
			[ window, "resize", () => { this.measure(); this.scrolled() } ],
			[ window, "pagehide", () => this.save() ],
			[ document, "visibilitychange", () => { if ( document.visibilityState === "hidden" ) this.save() } ],
			[ document, "keydown", ( event ) => this.keydown( event ) ],
			[ this.wordmarkLink, "pointerenter", () => this.enter() ],
			[ this.toggle, "pointerenter", () => this.enter() ],
			[ this.notice, "pointerenter", () => this.enter() ],
			[ this.wordmarkLink, "pointerleave", () => this.leave() ],
			[ this.toggle, "pointerleave", () => this.leave() ],
			[ this.notice, "pointerleave", () => this.leave() ],
			[ this.notice, "click", () => { if ( !this.closed && !this.searching() ) this.pushIn() } ],
			[ this.wrapper, "pointerleave", () => this.leave() ],
			[ this.wrapper, "focusin", () => { if ( this.nav.querySelector( ":focus-visible" ) ) this.enter() } ],
			[ this.wrapper, "focusout", () => this.leave() ]
		].filter( ( [ target ] ) => target )
		this.listeners.forEach( ( [ target, type, handler, options ] ) => target.addEventListener( type, handler, options ) )
		if ( place ) this.restore( place )
	}

	disconnect() {
		clearTimeout( this.enterTimer )
		clearTimeout( this.leaveTimer )
		clearTimeout( this.saveTimer )
		this.settle( false )
		cancelAnimationFrame( this.frame )
		cancelAnimationFrame( this.followFrame )
		if ( this.intersectionObserver ) this.intersectionObserver.disconnect()
		if ( this.resizeObserver ) this.resizeObserver.disconnect()
		if ( this.measureAgain && document.fonts ) document.fonts.removeEventListener( "loadingdone", this.measureAgain )
		if ( this.listeners ) this.listeners.forEach( ( [ target, type, handler, options ] ) => target.removeEventListener( type, handler, options ) )
		if ( this.items ) this.items.forEach( ( item ) => { item.inert = false } )
		if ( this.negative ) this.negative.remove()
		this.element.classList.remove( "nav_closed", "nav_instant", "nav_moving" )
		this.element.style.removeProperty( "--nav_width" )
		this.element.style.removeProperty( "--nav_wedge_top" )
		this.element.style.removeProperty( "--nav_wedge_bottom" )
		this.element.style.removeProperty( "--nav_fade_top_across" )
		this.element.style.removeProperty( "--nav_fade_top_down" )
		this.element.style.removeProperty( "--nav_fade_bottom_across" )
		this.element.style.removeProperty( "--nav_fade_bottom_up" )
		this.element.style.removeProperty( "--nav_fade_top_down_room" )
		this.element.style.removeProperty( "--nav_fade_bottom_up_room" )
	}

	// The wordmark, set in negative while the drawer is closed — white, blended by difference with what is behind it, blur and picture — can't be blended where it is: a blend reaches only what is in its own stacking context, and the nav
	// wrapper is one. So it is copied, aria-hidden, out of reach of the pointer and the keyboard, into a layer of the page's own, above the wrapper, which the stylesheet shows (#nav_negative) as the drawer closes. The copy has the id of the
	// original, which only the stylesheet reads: the first in the page is the original. The notice of copyright is not copied: closed, it is not shown, and the light switch stays
	makeNegative() {
		document.getElementById( "nav_negative" )?.remove()
		this.negative = document.createElement( "div" )
		this.negative.id = "nav_negative"
		this.negative.setAttribute( "aria-hidden", "true" )
		this.negative.inert = true
		const copies = [ this.wordmark ].filter( ( original ) => original ).map( ( original ) => original.cloneNode( true ) )
		copies.forEach( ( copy ) => copy.style.removeProperty( "anchor-name" ) )
		this.negative.append( ...copies )
		this.element.append( this.negative )
	}

	// what only the page can measure: how wide the nav is, which is how far the page has to be pulled back to fill the window, and how tall the two boxes of blur are at the left border. The long side of each triangle is the line
	// from the window's far corner — the top right for the wordmark, the bottom right for the light switch — past the far corner of what it is behind. The distances that have to be the same are the ones the eye takes, which are not those of
	// the boxes: the wordmark's box fills the width of the nav and counts the letter-spacing that trails its last letter, so it ends well after the letters do, and a line's box has room above and below its letters. So the letters are measured
	// where they are drawn (ink). The wordmark stands from the window's top left corner as far across as its first letter's side is, and as far down as its tallest letters' tops are; the line passes the bottom right corner of its ink
	// as far beyond it, across and down: the same distance, in the same direction. The light switch stands from the window's bottom left corner by its own offsets, and the line passes its top right corner that far beyond it,
	// across and up. That line meets the left border farther from the corner than the thing reaches, by as much as the thing's width takes of the way across: how far it reaches times
	// the window's width over what is left of the window's width beyond it. The wordmark's distance from the top of the nav doesn't change as the page
	// scrolls, so it is added to the distance the nav sticks at (top: 1em) rather than read where the nav happens to be. The blur fades out along each triangle's other two sides from where that room ends, the far corner the long side runs
	// through — across and down for the wordmark, across and up for the light switch. Across, the stylesheet fades it out by itself, logarithmically, all the way to the window's far corner; down and up it fades out over the thing's own
	// distance from the window's top, or bottom — or what is left of the box of blur beyond the room, where the long side meets the left border, if that is less. Those distances are handed to the stylesheet as they
	// are, which keeps the blur whole where the thing stands in it and fades it out just beyond
	measure() {
		if ( !this.wrapper.isConnected ) return

		const width = document.documentElement.clientWidth
		const beyond = ( edge ) => Math.max( width - edge, 1 )
		const stuck = parseFloat( getComputedStyle( this.wrapper ).top ) || 0
		const wrapper = this.wrapper.getBoundingClientRect()
		const toggle = this.toggle.getBoundingClientRect()
		const wordmark = this.ink( this.wordmark.children ) || this.wordmark.getBoundingClientRect()
		const sticking = ( y ) => stuck + y - wrapper.top
		const down = sticking( wordmark.bottom ) + sticking( wordmark.top )
		const up = ( window.innerHeight - toggle.top ) + ( window.innerHeight - toggle.bottom )
		this.element.style.setProperty( "--nav_width", `${ wrapper.width }px` )
		const wedgeTop = down * width / beyond( wordmark.right + wordmark.left )
		const wedgeBottom = up * width / beyond( toggle.right + toggle.left )
		this.element.style.setProperty( "--nav_wedge_top", `${ wedgeTop }px` )
		this.element.style.setProperty( "--nav_wedge_bottom", `${ wedgeBottom }px` )
		this.element.style.setProperty( "--nav_fade_top_across", `${ wordmark.right + wordmark.left }px` )
		this.element.style.setProperty( "--nav_fade_top_down", `${ down }px` )
		this.element.style.setProperty( "--nav_fade_bottom_across", `${ toggle.right + toggle.left }px` )
		this.element.style.setProperty( "--nav_fade_bottom_up", `${ up }px` )
		this.element.style.setProperty( "--nav_fade_top_down_room", `${ Math.max( Math.min( sticking( wordmark.top ), wedgeTop - down ), 1 ) }px` )
		this.element.style.setProperty( "--nav_fade_bottom_up_room", `${ Math.max( Math.min( window.innerHeight - toggle.bottom, wedgeBottom - up ), 1 ) }px` )
	}

	// Where the characters of some lines of text are inked, as one box, in the window: the box of a line counts what the eye doesn't — the letter-spacing that trails its last character, the room a font leaves above and below its
	// letters — so each line is measured on a canvas, set in the very font, size and spacing it is set in, and put where the line's text begins and stands on its baseline. Nothing, where that can't be done: a canvas that has no
	// letter-spacing, lines that have no text
	ink( lines ) {
		const context = ( this.canvas ||= document.createElement( "canvas" ) ).getContext( "2d" )
		if ( !( "letterSpacing" in context ) ) return null

		let ink = null
		for ( const line of lines ) {
			const text = line.textContent.trim()
			const range = document.createRange()
			range.selectNodeContents( line )
			const rect = range.getClientRects()[ 0 ]
			if ( !text || !rect ) continue

			const style = getComputedStyle( line )
			context.font = `${ style.fontStyle } ${ style.fontWeight } ${ style.fontSize } ${ style.fontFamily }`
			context.letterSpacing = style.letterSpacing === "normal" ? "0px" : style.letterSpacing
			const metrics = context.measureText( style.textTransform === "uppercase" ? text.toUpperCase() : text )
			const baseline = rect.top + metrics.fontBoundingBoxAscent
			const here = {
				left: rect.left - metrics.actualBoundingBoxLeft,
				right: rect.left + metrics.actualBoundingBoxRight,
				top: baseline - metrics.actualBoundingBoxAscent,
				bottom: baseline + metrics.actualBoundingBoxDescent
			}
			ink = ink ? { left: Math.min( ink.left, here.left ), right: Math.max( ink.right, here.right ), top: Math.min( ink.top, here.top ), bottom: Math.max( ink.bottom, here.bottom ) } : here
		}
		return ink
	}

	// A page being reloaded is put back where it was. The browser can't: after a hard reload (Cmd+Shift+R) it restores nothing at all, and after a soft one it puts the window at the same distance from the top in a page laid out the other way — the drawer open, which is
	// how a page is first drawn, where it was closed — so that it lands on something else, whole screens off. So each page keeps its own place, per address, in the tab's own storage — how far down the window was, whether the drawer was in, and how wide the nav is — and a
	// page that is reloaded is drawn with its drawer as it was left, from the first frame (the script at the top of the body, in the layout), and has its window put back where it was
	placeKey() {
		return `place:${ location.pathname }${ location.search }`
	}

	// what was kept for this address — but only for the first body of the document, and only if the document is a reload: whatever Turbo brings in later, and every visit, is put nowhere
	keptPlace() {
		const first = reloaded
		reloaded = false
		try {
			if ( !first || ( performance.getEntriesByType( "navigation" )[ 0 ] || {} ).type !== "reload" ) return null
			const place = JSON.parse( sessionStorage.getItem( this.placeKey() ) )
			return place && Number.isFinite( place.y ) ? place : null
		} catch ( error ) {
			return null
		}
	}

	// on pagehide, which a reload fires, and a moment after each scroll; never while the window is being put back, when where it is means nothing yet
	save() {
		if ( this.restoring ) return
		try {
			sessionStorage.setItem( this.placeKey(), JSON.stringify( { y: Math.round( window.scrollY ), closed: this.closed, width: this.element.style.getPropertyValue( "--nav_width" ), ...this.anchor() } ) )
		} catch ( error ) {}
	}

	// what the window is looking at, as something the page can find again: the nearest thing with an id around the point at its middle, if it is no taller than three windows, and where its top is in the window — so that it can be put back there whatever
	// has come in above it since, which a distance from the top can't be
	anchor() {
		const block = this.blockAt( window.innerWidth / 2, window.innerHeight / 2 )
		const thing = block && block.closest( "[id]" )
		if ( !thing || thing === document.body || thing.getBoundingClientRect().height > window.innerHeight * 3 ) return null
		return { anchor: thing.id, top: Math.round( thing.getBoundingClientRect().top ) }
	}

	// the window put back where it was, in the layout it was left in: what it was looking at put where it was in it — and kept there frame after frame while the page is still finding its height, since a picture not yet known to be as tall as it will be, above the
	// window, grows when it arrives — until the page has held still for a third of a second after loading, or a few seconds have passed, or a person takes the controls. The browser's own scroll anchoring would choose something else to hold still, in a page that has not
	// found its height, so it stands aside meanwhile. Where there was nothing to hold to, the same distance from the top is all there is. The drawer decides nothing meanwhile: it is as it was left, and is asked again once the window is back
	restore( place ) {
		this.restoring = true
		this.restoreHolds = 0
		this.restoreStarted = performance.now()
		document.documentElement.style.overflowAnchor = "none"
		this.restoreInterrupts = [ "wheel", "touchstart", "keydown", "pointerdown" ].map( ( type ) => {
			const handler = () => this.settle()
			window.addEventListener( type, handler, { passive: true } )
			return [ type, handler ]
		} )
		const target = () => {
			const thing = place.anchor && document.getElementById( place.anchor )
			return thing ? thing.getBoundingClientRect().top + window.scrollY - place.top : place.y
		}
		const step = () => {
			if ( !this.restoring ) return

			const where = target()
			window.scrollTo( { top: where, behavior: "instant" } )
			this.restoreHolds = Math.abs( window.scrollY - where ) < 1 ? this.restoreHolds + 1 : 0
			if ( ( this.restoreHolds >= HOLD_FRAMES && document.readyState === "complete" ) || performance.now() - this.restoreStarted > RESTORE_TIME ) return this.settle()
			this.restoreFrame = requestAnimationFrame( step )
		}
		step()
	}

	// the window is back, or is not going to be, or a person has taken it: the drawer is asked again, unless the page is going away
	settle( decide = true ) {
		if ( !this.restoring ) return

		this.restoring = false
		cancelAnimationFrame( this.restoreFrame )
		document.documentElement.style.removeProperty( "overflow-anchor" )
		this.restoreInterrupts.forEach( ( [ type, handler ] ) => window.removeEventListener( type, handler ) )
		if ( decide ) this.update()
	}

	// the header gone is the header out of the window, above it: scrolled out, not yet scrolled to. The first time this is said the drawer is put where it belongs at once —
	// a page reloaded half way down, a visit restored — not slid there
	watch( entries ) {
		const entry = entries[ entries.length - 1 ]
		this.headerGone = !entry.isIntersecting && entry.boundingClientRect.bottom <= 0
		if ( this.started ) return this.update()

		this.started = true
		this.element.classList.add( "nav_instant" )
		this.update()
		requestAnimationFrame( () => requestAnimationFrame( () => this.element.classList.remove( "nav_instant" ) ) )
	}

	// What the page asks for by itself is the drawer closed once its header is out of the window, the page not at an edge, and nothing holding the drawer out — and not at all in a part of the site set not to, where only a drawer pushed in by hand is closed. One pushed in by hand stays in until the page asks for it in too — there is nothing
	// left to hold from then on — and whatever either says it is out while the pointer or the keyboard is in it, and while the search is open
	update() {
		if ( this.restoring ) return

		const asked = this.closesItselfValue && this.headerGone && !this.atEdge() && this.pinnedAt === null
		if ( this.pushedIn && asked ) this.pushedIn = false
		const closed = ( asked || this.pushedIn ) && !this.hovering && !this.searching()
		if ( closed === this.closed ) return

		this.follow()
		this.closed = closed
		this.element.classList.toggle( "nav_closed", closed )
		// out of reach of the keyboard and the pointer, and of a screen reader, as long as it is out of the window
		this.items.forEach( ( item ) => { item.inert = closed } )
	}

	// at the top or the bottom of the page, and held there until the page is a good way off, so that a window resting at an edge does not set the whole page changing width at the least scroll
	atEdge() {
		const near = ( distance ) => window.scrollY <= distance || window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - distance
		if ( near( EDGE ) ) this.edgeHeld = true
		else if ( !near( EDGE_RELEASE ) ) this.edgeHeld = false
		return this.edgeHeld
	}

	// The page is wider, or narrower, and everything in it taller or shorter, by the width of the nav: the window would be left looking at something else, whole screens away. The browser's own scroll anchoring
	// doesn't follow that, since it stands aside whenever a margin of an ancestor of what it holds moves, as the page's own does here. So what the window is looking at — what is at its middle — is followed through the change,
	// frame after frame, by the distance its place in the page moves, and the window is scrolled by as much. Its place in the page, not on the screen, so that a reader scrolling meanwhile is not worked against
	follow() {
		cancelAnimationFrame( this.followFrame )
		const block = this.blockAt( window.innerWidth / 2, window.innerHeight / 2 )
		if ( !block ) return

		const middle = window.innerHeight / 2
		const first = block.getBoundingClientRect()
		const ratio = first.height > 0 ? ( middle - first.top ) / first.height : 0
		const place = () => {
			const box = block.getBoundingClientRect()
			return box.top + window.scrollY + ratio * box.height
		}
		let was = place()
		let last = window.scrollY
		let owed = 0
		const until = performance.now() + FOLLOW_TIME
		this.element.classList.add( "nav_moving" )
		const step = () => {
			if ( !block.isConnected ) return this.element.classList.remove( "nav_moving" )

			// the page getting shorter than the window's place in it, the browser has pulled the window back to its new end by itself: that much of the point's move is already made. What is too small to make is carried to the next frame
			const now = place()
			const pulled = Math.min( 0, document.documentElement.scrollHeight - window.innerHeight - last )
			owed += now - was - pulled
			was = now
			if ( Math.abs( owed ) >= 0.5 ) {
				window.scrollBy( { top: owed, behavior: "instant" } )
				if ( this.pinnedAt !== null ) this.pinnedAt += owed
				owed = 0
			}
			last = window.scrollY
			if ( performance.now() < until ) this.followFrame = requestAnimationFrame( step )
			else this.element.classList.remove( "nav_moving" )
		}
		this.followFrame = requestAnimationFrame( step )
	}

	// the block the window is looking into: what is at the point, taken up to the largest thing that is still no taller than a window and a half, so that a picture and its words are one — and, where what is at
	// the point is the gap in something taller (the page between its pictures), down to the part of that which lies nearest to the point
	blockAt( x, y ) {
		let block = document.elementFromPoint( x, y )
		if ( !block || block === document.documentElement || block === document.body ) return null

		const limit = window.innerHeight * 1.5
		const distance = ( child ) => {
			const box = child.getBoundingClientRect()
			return y < box.top ? box.top - y : y > box.bottom ? y - box.bottom : 0
		}
		while ( block.getBoundingClientRect().height > limit ) {
			const children = [ ...block.children ].filter( ( child ) => child.getBoundingClientRect().height > 0 )
			if ( !children.length ) break
			block = children.reduce( ( nearest, child ) => distance( child ) < distance( nearest ) ? child : nearest )
		}
		while ( block.parentElement && block.parentElement !== document.body && block.parentElement.getBoundingClientRect().height <= limit ) block = block.parentElement
		return block
	}

	searching() {
		return this.wrapper.classList.contains( "search_open" )
	}

	// the pointer is somewhere in the nav, or the keyboard focus is — which includes the light switch and its notice, but not the search, which stands beside the nav and is asked after separately
	engaged() {
		return this.wrapper.matches( ":hover" ) || this.nav.querySelector( ":focus-visible" ) !== null
	}

	scrolled() {
		clearTimeout( this.saveTimer )
		this.saveTimer = setTimeout( () => this.save(), SAVE_DELAY )
		if ( this.frame ) return
		this.frame = requestAnimationFrame( () => {
			this.frame = null
			if ( this.pinnedAt !== null && Math.abs( window.scrollY - this.pinnedAt ) > ESCAPE_DISTANCE ) this.pinnedAt = null
			this.update()
		} )
	}

	// Escape, unless it is the search's own to close: the drawer's handle. With the drawer in, it comes out, and is held out until the page has been scrolled a little further on. With it out, it goes in, and is held in (see update), the pointer
	// taken off it, which may be where the pointer was, and no longer is once it is in
	keydown( event ) {
		if ( event.key !== "Escape" || event.defaultPrevented || this.searching() ) return

		if ( this.closed ) {
			this.pushedIn = false
			this.pinnedAt = window.scrollY
			this.update()
		} else {
			this.pushIn()
		}
	}

	// The drawer pushed in by hand — by Escape, or by a click on the notice of copyright, which it shows while it is out — and held in (see update), the point taken off it, which may be where the pointer was, and no longer is once it is in
	pushIn() {
		clearTimeout( this.enterTimer )
		clearTimeout( this.leaveTimer )
		this.hovering = false
		this.pinnedAt = null
		this.pushedIn = true
		this.update()
	}

	// a moment's grace both ways, so that the pointer passing over the wordmark on its way somewhere else opens nothing, and that crossing from the wordmark to the links
	// doesn't close what it has just opened
	enter() {
		clearTimeout( this.leaveTimer )
		clearTimeout( this.enterTimer )
		this.enterTimer = setTimeout( () => {
			this.hovering = true
			this.update()
		}, ENTER_DELAY )
	}

	leave() {
		clearTimeout( this.enterTimer )
		clearTimeout( this.leaveTimer )
		this.leaveTimer = setTimeout( () => {
			this.hovering = this.engaged()
			this.update()
		}, LEAVE_DELAY )
	}
}

//	nav_drawer_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
