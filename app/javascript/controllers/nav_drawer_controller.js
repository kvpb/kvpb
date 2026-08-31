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
// the type of navigation (navigation_contents-first) whose labels are set on what is behind them, and whose header is scaled with the wordmark — which every type of navigation scales as it closes: its blur is made round the wordmark as it is then (see measureScaled)
const NAVIGATION_CONTENTSFIRST = "contents-first"
// the type with no navigation (navigation_none): the same floating, with the wordmark, the light switch and the notice in a layer that has no nav in it, and no labels
const NAVIGATION_NONE = "none"
// the same with a bar in the page, under the header (navigation_bar)
const NAVIGATION_BAR = "bar"

// only the first body of a document can be a page being reloaded: one that Turbo swaps in later never is
let reloaded = true
// whether the page that comes is gone back to, or forward, which Turbo puts the window of back where it was, but no list
let returned = false
document.addEventListener( "turbo:visit", ( event ) => { returned = event.detail.action === "restore" } )

export default class extends Controller {
	// whether the page asks for the drawer closed by itself once its header is out of the window, as the back end has set it for the part of the site the page is in: off, in the part about Karl, the drawer is closed by hand, with Escape, and by nothing else
	// static values = { closesItself: { type: Boolean, default: true } }
	// and which type of navigation the page has (ApplicationHelper::NAVIGATION_TYPES, said by the body's data-nav-drawer-type-value): "drawer", as it has always been built, or "contents-first", whose wordmark is scaled down as the drawer closes
	static values = { closesItself: { type: Boolean, default: true }, type: { type: String, default: "drawer" } }

	connect() {
		this.header = document.getElementById( "section_header" )
		this.wrapper = document.getElementById( "nav_wrapper" )
		// this.nav = this.wrapper && this.wrapper.querySelector( "nav" )
		// where a part has no navigation the layer is all there is of it: its header holds the wordmark, its footer the light switch and the notice, and there are no links to slide out
		this.nav = this.wrapper && ( this.wrapper.querySelector( "nav" ) || this.wrapper )
		this.wordmark = document.getElementById( "wordmark" )
		this.toggle = document.getElementById( "theme_toggle" )
		this.second = document.getElementById( "second_toggle" )
		this.notice = document.getElementById( "copyright_notice_block" )
		// a page that stands still, as the map's did when it had a drawer, has a list that is scrolled in its stead ([data-nav-drawer-scrolled]): what is told of any other page by how far down the window is, is told of this one by how far down its list is, whose header never leaves the window
		this.list = document.querySelector( "[data-nav-drawer-scrolled]" )
		const place = this.keptPlace()
		if ( this.list && ( place || returned ) ) this.list.scrollTop = this.keptList()
		this.keepList()
		if ( !place || !place.closed ) this.element.classList.remove( "nav_closed", "nav_instant" )
		if ( !this.header || !this.nav || !this.wordmark || !this.toggle ) {
			this.element.classList.remove( "nav_closed", "nav_instant" )
			return
		}

		this.wordmarkLink = this.wordmark.closest( "a" ) || this.wordmark
		// this.items = [ ...this.nav.children ].filter( ( child ) => child !== this.wordmarkLink && child !== this.toggle && child !== this.notice )
		this.items = this.nav === this.wrapper ? [] : [ ...this.nav.children ].filter( ( child ) => ![ this.wordmarkLink, this.toggle, this.second, this.notice ].includes( child ) )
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
		this.makeNoticeNegative()
		// if ( this.typeValue === NAVIGATION_CONTENTSFIRST ) this.makeNegativeLabels()
		if ( this.typeValue === NAVIGATION_CONTENTSFIRST && this.nav !== this.wrapper ) this.makeNegativeLabels()
		this.measure()
		// where the letters are inked depends on the fonts they are set in, which may come after the page does
		if ( document.fonts ) {
			this.measureAgain = () => this.measure()
			document.fonts.addEventListener( "loadingdone", this.measureAgain )
			document.fonts.ready.then( this.measureAgain )
		}
		this.resizeObserver = new ResizeObserver( () => this.measure() )
		this.resizeObserver.observe( this.wrapper )
		// the page grows taller as its pictures come in, without being scrolled or resized, and where its bottom edge is goes with it (see footing)
		this.heightObserver = new ResizeObserver( () => this.footing() )
		this.heightObserver.observe( document.body )
		this.intersectionObserver = new IntersectionObserver( ( entries ) => this.watch( entries ) )
		this.intersectionObserver.observe( this.header )

		this.listeners = [
			[ window, "scroll", () => this.scrolled(), { passive: true } ],
			[ this.list, "scroll", () => this.scrolled(), { passive: true } ],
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
		if ( this.heightObserver ) this.heightObserver.disconnect()
		if ( this.measureAgain && document.fonts ) document.fonts.removeEventListener( "loadingdone", this.measureAgain )
		if ( this.listeners ) this.listeners.forEach( ( [ target, type, handler, options ] ) => target.removeEventListener( type, handler, options ) )
		if ( this.items ) this.items.forEach( ( item ) => { item.inert = false } )
		if ( this.negative ) this.negative.remove()
		if ( this.noticeNegative ) this.noticeNegative.remove()
		if ( this.negativeLabels ) this.negativeLabels.remove()
		if ( this.labelListeners ) this.labelListeners.forEach( ( [ target, type, handler, options ] ) => target.removeEventListener( type, handler, options ) )
		if ( this.groundObserver ) this.groundObserver.disconnect()
		if ( this.groundResize ) this.groundResize.disconnect()
		cancelAnimationFrame( this.groundFrame )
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
		this.element.style.removeProperty( "--nav_wedge_top_full" )
		this.element.style.removeProperty( "--nav_fade_top_across_full" )
		this.element.style.removeProperty( "--nav_fade_top_down_full" )
		this.element.style.removeProperty( "--nav_fade_top_down_room_full" )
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

	// the notice of copyright's negative, made as the wordmark's is, for the types that float: everywhere but at the bottom edge of the page the notice's text is the negative of what is behind it, the light switch left as it is (Karl, 2026-12-22:
	// "Of course also color the text inverted, in this state only the text, not the switch."). A layer of its own, the stylesheet bringing it and taking it out by the bottom edge, as the wordmark's goes by the top one
	makeNoticeNegative() {
		document.getElementById( "nav_negative_notice" )?.remove()
		if ( !this.floats() || !this.notice ) return
		this.noticeNegative = document.createElement( "div" )
		this.noticeNegative.id = "nav_negative_notice"
		this.noticeNegative.setAttribute( "aria-hidden", "true" )
		this.noticeNegative.inert = true
		this.noticeNegative.append( this.notice.cloneNode( true ) )
		this.element.append( this.noticeNegative )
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
		// if ( this.typeValue === NAVIGATION_CONTENTSFIRST ) return this.measureContentsFirst()
		// the wordmark is scaled down as the drawer closes, whatever the type of navigation (Karl, 2026-12-21), so it is the wordmark as it is then that the blur is made round, for every type: what follows, as it was, is not reached
		// but with the types that float the blur is seen with the wordmark at either size, away from the top of the page (Karl, 2026-12-21), so it is made round both, the stylesheet taking between the two by the drawer's own number
		if ( this.floats() ) return this.measureBothSizes()
		return this.measureScaled()

		const width = document.documentElement.clientWidth
		const beyond = ( edge ) => Math.max( width - edge, 1 )
		const stuck = parseFloat( getComputedStyle( this.wrapper ).top ) || 0
		const wrapper = this.wrapper.getBoundingClientRect()
		const toggle = this.switchBox()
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

	// The same, for every type of navigation (see measure), the wordmark of which is scaled down, about its top left corner, as the drawer closes (--navigation_wordmark_scale, in style.css), and
	// the blur is only seen with the drawer closed: so it is made round the wordmark as it is then. Its ink is measured at full size, where it is drawn, and brought in towards the corner it is scaled about by as much as the
	// wordmark is. The scale is put to 1 while the wordmark is measured, whatever the drawer is doing, and given back as it was; nothing is drawn in between. The nav floats, which it does where it is, not where it sticks
	measureScaled() {
		if ( !this.wrapper.isConnected ) return

		const width = document.documentElement.clientWidth
		const beyond = ( edge ) => Math.max( width - edge, 1 )
		const stuck = parseFloat( getComputedStyle( this.wrapper ).top ) || 0
		const scale = parseFloat( getComputedStyle( this.element ).getPropertyValue( "--navigation_wordmark_scale" ) ) || 1
		const kept = this.wordmark.style.scale
		this.wordmark.style.scale = "1"
		const wrapper = this.wrapper.getBoundingClientRect()
		const toggle = this.switchBox()
		// const corner = this.wordmark.getBoundingClientRect()
		// const full = this.ink( this.wordmark.children ) || corner
		const box = this.wordmark.getBoundingClientRect()
		const corner = this.unshifted( box )
		const full = this.unshifted( this.ink( this.wordmark.children ) || box )
		this.wordmark.style.scale = kept
		const smaller = ( edge, about ) => about + ( edge - about ) * scale
		const wordmark = { left: smaller( full.left, corner.left ), right: smaller( full.right, corner.left ), top: smaller( full.top, corner.top ), bottom: smaller( full.bottom, corner.top ) }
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

	// the types that float over the page: navigation_contents-first, and navigation_none, which has the same layer with no navigation in it
	// a French title stands the word mark aside to the right of its "de" at the top of the page (style.css): the blur is made round it as it stands in
	// its corner, where it is once the title is gone and the blur is seen
	unshifted( box ) {
		const shift = parseFloat( getComputedStyle( this.wordmarkLink ).translate ) || 0
		return { left: box.left - shift, right: box.right - shift, top: box.top, bottom: box.bottom }
	}

	floats() {
		// return this.typeValue === NAVIGATION_CONTENTSFIRST || this.typeValue === NAVIGATION_NONE
		return [ NAVIGATION_CONTENTSFIRST, NAVIGATION_NONE, NAVIGATION_BAR ].includes( this.typeValue )
	}

	// the box of the light switch, and of the second switch with it where a part has one
	switchBox() {
		const box = this.toggle.getBoundingClientRect()
		const right = this.second?.getBoundingClientRect().right || box.right
		return { left: box.left, top: box.top, right, bottom: box.bottom }
	}

	// The same as measureScaled, for a layer whose blur is seen at both sizes of the wordmark: the top triangle is measured twice, round the wordmark scaled down — as it has always been — and round it at its full size, the second under the same names with _full after
	// them; the bottom one is the light switch's, which is not scaled, and is measured once. The stylesheet takes between the two by --drawer: the one the drawer closed has, the other open
	measureBothSizes() {
		if ( !this.wrapper.isConnected ) return

		const width = document.documentElement.clientWidth
		const beyond = ( edge ) => Math.max( width - edge, 1 )
		const stuck = parseFloat( getComputedStyle( this.wrapper ).top ) || 0
		const scale = parseFloat( getComputedStyle( this.element ).getPropertyValue( "--navigation_wordmark_scale" ) ) || 1
		const kept = this.wordmark.style.scale
		this.wordmark.style.scale = "1"
		const wrapper = this.wrapper.getBoundingClientRect()
		const toggle = this.switchBox()
		// const corner = this.wordmark.getBoundingClientRect()
		// const full = this.ink( this.wordmark.children ) || corner
		const box = this.wordmark.getBoundingClientRect()
		const corner = this.unshifted( box )
		const full = this.unshifted( this.ink( this.wordmark.children ) || box )
		this.wordmark.style.scale = kept
		const sticking = ( y ) => stuck + y - wrapper.top
		const set = ( name, value ) => this.element.style.setProperty( name, `${ value }px` )
		const top = ( factor ) => {
			const smaller = ( edge, about ) => about + ( edge - about ) * factor
			const wordmark = { left: smaller( full.left, corner.left ), right: smaller( full.right, corner.left ), top: smaller( full.top, corner.top ), bottom: smaller( full.bottom, corner.top ) }
			const down = sticking( wordmark.bottom ) + sticking( wordmark.top )
			const wedge = down * width / beyond( wordmark.right + wordmark.left )
			return { wedge, across: wordmark.right + wordmark.left, down, room: Math.max( Math.min( sticking( wordmark.top ), wedge - down ), 1 ) }
		}
		this.element.style.setProperty( "--nav_width", `${ wrapper.width }px` )
		for ( const [ suffix, factor ] of [ [ "", scale ], [ "_full", 1 ] ] ) {
			const triangle = top( factor )
			set( `--nav_wedge_top${ suffix }`, triangle.wedge )
			set( `--nav_fade_top_across${ suffix }`, triangle.across )
			set( `--nav_fade_top_down${ suffix }`, triangle.down )
			set( `--nav_fade_top_down_room${ suffix }`, triangle.room )
		}
		const up = ( window.innerHeight - toggle.top ) + ( window.innerHeight - toggle.bottom )
		const wedgeBottom = up * width / beyond( toggle.right + toggle.left )
		set( "--nav_wedge_bottom", wedgeBottom )
		set( "--nav_fade_bottom_across", toggle.right + toggle.left )
		set( "--nav_fade_bottom_up", up )
		set( "--nav_fade_bottom_up_room", Math.max( Math.min( window.innerHeight - toggle.bottom, wedgeBottom - up ), 1 ) )
		// the triangle above is the switch's alone, which is what there is to blur behind with the drawer closed, the notice being erased then. With the drawer open the notice is shown, so it is made a second time round the two (Karl, 2026-12-22), its long side passing the end of the longest line of the notice, at the switch's own height
		const ends = [ ...( this.notice?.children || [] ) ].map( ( line ) => {
			const range = document.createRange()
			range.selectNodeContents( line )
			return range.getBoundingClientRect().right
		} )
		const pair = Math.max( toggle.right, ...ends ) + toggle.left
		const wedgePair = up * width / beyond( pair )
		set( "--nav_wedge_bottom_full", wedgePair )
		set( "--nav_fade_bottom_across_full", pair )
		set( "--nav_fade_bottom_up_room_full", Math.max( Math.min( window.innerHeight - toggle.bottom, wedgePair - up ), 1 ) )
	}

	// The labels of the navigation of the type navigation_contents-first are set on what is behind them, which the stylesheet reads in data-ground, on each label: "blurred" where there is a picture to blur — and their text then the
	// negative of it, which only a layer of the page's own can blend, the nav wrapper being a stacking context that no blend can reach out of, as the wordmark's negative is made (see makeNegative): a copy of the navigation, its
	// labels alone, aria-hidden and out of reach of the pointer, which takes the room the original takes, and is blended by difference — and "solid" where there is nothing but the page behind a label: the page's colour, opaque, and
	// the original's own text. A label is looked at wherever it can have been moved onto something else: the page scrolled, the window resized, a picture arrived, the drawer come out
	makeNegativeLabels() {
		document.getElementById( "nav_negative_labels" )?.remove()
		const copy = this.nav.cloneNode( true )
		copy.removeAttribute( "id" )
		copy.querySelectorAll( "#theme_toggle, #second_toggle, #second_toggle_hint, #copyright_notice_block" ).forEach( ( part ) => part.remove() )
		copy.querySelectorAll( "*" ).forEach( ( part ) => [ "data-action", "data-controller", "href", "target", "rel", "tabindex", "inert" ].forEach( ( name ) => part.removeAttribute( name ) ) )
		const originals = [ ...this.nav.children ].filter( ( child ) => ![ this.toggle, this.second, this.notice ].includes( child ) && child.id !== "second_toggle_hint" )
		const copies = [ ...copy.children ]
		// the wordmark's link stays in the copy, unseen, for the room it takes
		const holder = copies[ originals.indexOf( this.wordmarkLink ) ]
		if ( holder ) holder.style.visibility = "hidden"
		const isLabel = ( part ) => !part.querySelector( "#wordmark" ) && ( part.matches( "a" ) || part.classList.contains( "section_empty" ) )
		this.labels = originals.map( ( original, index ) => [ original, copies[ index ] ] ).filter( ( [ original, mirror ] ) => mirror && isLabel( original ) )
		this.negativeLabels = document.createElement( "div" )
		this.negativeLabels.id = "nav_negative_labels"
		this.negativeLabels.setAttribute( "aria-hidden", "true" )
		this.negativeLabels.inert = true
		this.negativeLabels.append( copy )
		this.element.append( this.negativeLabels )

		const soon = () => this.groundSoon()
		this.labelListeners = [
			[ window, "scroll", soon, { passive: true } ],
			[ window, "resize", soon ],
			// a picture arriving: load does not bubble, so it is heard on the way down
			[ document, "load", soon, true ],
			[ this.element, "transitionend", ( event ) => { if ( event.propertyName === "--drawer" ) soon() } ]
		]
		// the one pointed at is grown in the copy as it is in the original
		this.labels.forEach( ( [ original, mirror ] ) => {
			this.labelListeners.push( [ original, "pointerenter", () => mirror.toggleAttribute( "data-hover", true ) ], [ original, "pointerleave", () => mirror.toggleAttribute( "data-hover", false ) ] )
		} )
		this.labelListeners.forEach( ( [ target, type, handler, options ] ) => target.addEventListener( type, handler, options ) )
		this.groundObserver = new MutationObserver( soon )
		this.groundObserver.observe( this.element, { attributes: true, attributeFilter: [ "class" ] } )
		this.groundResize = new ResizeObserver( soon )
		const main = document.querySelector( "main" )
		if ( main ) this.groundResize.observe( main )
		this.groundSoon()
	}

	groundSoon() {
		if ( this.groundFrame ) return

		this.groundFrame = requestAnimationFrame( () => {
			this.groundFrame = null
			this.ground()
		} )
	}

	// what each label is set on, by what is behind it — not looked at while the drawer is closed, when no label is there to be set, and looked at as soon as it comes out
	ground() {
		if ( !this.labels || this.closed ) return

		for ( const [ original, mirror ] of this.labels ) {
			const ground = this.pictureBehind( original ) ? "blurred" : "solid"
			if ( original.dataset.ground === ground ) continue

			original.dataset.ground = ground
			mirror.dataset.ground = ground
		}
	}

	// Whether there is a picture under a label, under three points along it. Where the label is, not where it is going: the point it is rotated about, the middle of its left side, from the nav wrapper's corner and the label's place in the column,
	// whatever the drawer has moved it by, and along the line of its angle — so that a label coming out is set on what it is coming out onto, not on what it passes
	pictureBehind( label ) {
		const wrapper = this.wrapper.getBoundingClientRect()
		const angle = ( parseFloat( getComputedStyle( this.element ).getPropertyValue( "--navigation_contents-first_angle" ) ) || 0 ) * Math.PI / 180
		const from = [ wrapper.left + label.offsetLeft, wrapper.top + label.offsetTop + label.offsetHeight / 2 ]
		return [ 0.15, 0.5, 0.85 ].some( ( share ) => {
			const x = from[ 0 ] + Math.cos( angle ) * label.offsetWidth * share
			const y = from[ 1 ] + Math.sin( angle ) * label.offsetWidth * share
			return document.elementsFromPoint( x, y ).some( ( thing ) => this.isPicture( thing ) )
		} )
	}

	// a picture, or a video, or whatever is drawn instead of the page's colour: not the page itself, and not the navigation's own layers
	isPicture( thing ) {
		if ( thing === document.documentElement || thing === document.body || thing.closest( "#nav_wrapper, #nav_negative, #nav_negative_labels, #cursor_hint" ) ) return false
		if ( thing.matches( "img, picture, video, canvas, svg, iframe" ) ) return true

		return getComputedStyle( thing ).backgroundImage !== "none"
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
		this.keepList()
		try {
			sessionStorage.setItem( this.placeKey(), JSON.stringify( { y: Math.round( window.scrollY ), closed: this.closed, width: this.element.style.getPropertyValue( "--nav_width" ), ...this.anchor() } ) )
		} catch ( error ) {}
	}

	// where the list of a page that stands still is, which is one for all of its addresses: opening one of the map's places, or going back from it, leaves it where it is
	keepList() {
		try {
			if ( this.list ) sessionStorage.setItem( `list:${ location.pathname }`, this.list.scrollTop )
		} catch ( error ) {}
	}

	keptList() {
		try {
			return Number( sessionStorage.getItem( `list:${ location.pathname }` ) )
		} catch ( error ) {
			return 0
		}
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

		// with the type navigation_contents-first, which floats over the page, the wordmark is over the page's content away from the top and the bottom of the page: the stylesheet makes it the negative there, visible or hidden (nav_over_content)
		// if ( this.typeValue === NAVIGATION_CONTENTSFIRST ) this.element.classList.toggle( "nav_over_content", !this.atEdge() )
		// if ( this.typeValue === NAVIGATION_CONTENTSFIRST || this.typeValue === NAVIGATION_NONE ) this.element.classList.toggle( "nav_over_content", !this.atEdge() )
		// the wordmark is the negative, with the blur behind it, the moment the page is scrolled off its top, and at its bottom too, where it is full size again; and normal at the top, whatever its size (Karl, 2026-12-21)
		if ( this.floats() ) this.element.classList.toggle( "nav_over_content", window.scrollY > 0 )
		this.footing()

		// const asked = this.closesItselfValue && this.headerGone && !this.atEdge() && this.pinnedAt === null
		const asked = this.closesItselfValue && ( this.headerGone || Boolean( this.list ) ) && !this.atEdge() && this.pinnedAt === null
		if ( this.pushedIn && asked ) this.pushedIn = false
		const closed = ( asked || this.pushedIn ) && !this.hovering && !this.searching()
		if ( closed === this.closed ) return

		this.follow()
		this.closed = closed
		this.element.classList.toggle( "nav_closed", closed )
		// out of reach of the keyboard and the pointer, and of a screen reader, as long as it is out of the window
		this.items.forEach( ( item ) => { item.inert = closed } )
	}

	// the light switch and its notice stand at the bottom of the window, so it is the page's bottom edge that says whether they are over its content, as its top edge says for the wordmark: the stylesheet reads it in nav_footer_over_content, for the notice's negative and, with the drawer, for the blur (see navigation_contents-first.css)
	footing() {
		if ( !this.floats() ) return
		this.element.classList.toggle( "nav_footer_over_content", window.scrollY + window.innerHeight < document.documentElement.scrollHeight - EDGE )
	}

	// how far down the page is, or its list where it stands still
	down() {
		return this.list ? this.list.scrollTop : window.scrollY
	}

	// at the top or the bottom of the page, and held there until the page is a good way off, so that a window resting at an edge does not set the whole page changing width at the least scroll
	atEdge() {
		// const near = ( distance ) => window.scrollY <= distance || window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - distance
		// only at its top for a list, which has nothing under it to be read with the navigation, and would be made longer by it, and so no longer at its bottom
		const near = ( distance ) => this.down() <= distance || ( !this.list && window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - distance )
		if ( near( EDGE ) ) this.edgeHeld = true
		else if ( !near( EDGE_RELEASE ) ) this.edgeHeld = false
		return this.edgeHeld
	}

	// The page is wider, or narrower, and everything in it taller or shorter, by the width of the nav: the window would be left looking at something else, whole screens away. The browser's own scroll anchoring
	// doesn't follow that, since it stands aside whenever a margin of an ancestor of what it holds moves, as the page's own does here. So what the window is looking at — what is at its middle — is followed through the change,
	// frame after frame, by the distance its place in the page moves, and the window is scrolled by as much. Its place in the page, not on the screen, so that a reader scrolling meanwhile is not worked against
	follow() {
		cancelAnimationFrame( this.followFrame )
		// at the top of the page, with the type navigation_contents-first, whose header grows and shrinks as the drawer comes out and goes in, the window is left at the top — where the header is — and not held where the content was, which would leave it a header's growth down, the header cut off
		// if ( this.typeValue === NAVIGATION_CONTENTSFIRST && window.scrollY <= EDGE ) return
		// and so for every type (Karl, 2026-12-21, three screenshots: the header cut off by the top of the window): with the drawer's, the page grows and shrinks across as it comes out and goes in, so what is under the window's middle is somewhere else, and the window, held there, came to rest 71px down at a narrow width
		if ( window.scrollY <= EDGE ) return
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
			if ( this.pinnedAt !== null && Math.abs( this.down() - this.pinnedAt ) > ESCAPE_DISTANCE ) this.pinnedAt = null
			this.update()
		} )
	}

	// Escape, unless it is the search's own to close: the drawer's handle. With the drawer in, it comes out, and is held out until the page has been scrolled a little further on. With it out, it goes in, and is held in (see update), the pointer
	// taken off it, which may be where the pointer was, and no longer is once it is in
	keydown( event ) {
		if ( event.key !== "Escape" || event.defaultPrevented || this.searching() ) return

		if ( this.closed ) {
			this.pushedIn = false
			this.pinnedAt = this.down()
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
