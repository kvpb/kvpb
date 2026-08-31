import { Controller } from "@hotwired/stimulus"

// What tells a visitor that the navigation, shut like a drawer once the header has left the window, comes out again when the pointer goes to the light switch or to the wordmark: a cursor, flown in from the window's top right corner to the knob of the light switch, its tip on the centre of the knob, each time the
// drawer is closed, and flown out through the window's bottom left corner each time the drawer comes out. The knob is in the top half of the switch while the appearance is the light one and in the bottom half while it is the dark one, and when the appearance changes the cursor goes to where the knob has gone,
// in the same way. Drawn in negative on its way, white blended by difference with whatever it passes over, it goes as the cursor of a terminal does that smears — kitty's, Neovide's, Ghostty's, the one that stretches from where it was to where it is when it jumps —: not a streak of fainter copies of itself, but one
// solid shape, the shape of the cursor swept along the places it has been in the last moments, so that the front of it is the cursor where it is, the back of it is the cursor where it was a moment ago, and between them it is as wide as the cursor is. And as fast as that one, which was measured on a recording of Vim, jump
// after jump: the front of the smear is a third of the way at the first frame, at sixty a second, and nine tenths of it at the second, and has arrived at the third; the back is let go a frame and a half after, and follows the same way; four frames, some seventy thousandths of a second, from end to end, a time that
// does not depend on the distance. The cursor is a spring that goes at that rate, with hardly any bump left in it, and the back of the shape is its place 0.032 s before. It is in negative at full strength, in flight and at rest, where, in the second it idles on the knob, it blinks, fast, three times and a fourth that is the last, after which it is not seen again until the drawer comes out, when it is back at once, with no delay, to fly out: the sign that something is to be pointed at here
//
// The shape is the outermost one of a cursor of macOS Sequoia, and nothing inside it: no fill, no outline, no shading. For now it is the same for every system: the arrow that the system's own cursor for the contextual menu is drawn with, read from its file with the document icon beside it left out, for a
// visitor whose pointer hovers, and the system's pointing hand, its fingertip on the knob, and a ring that spreads from it as it touches down, for a visitor with no pointer that hovers, which is every visitor with a touch screen alone: on a phone there is no mouse to show. The variants for the other systems
// are one of the settings' choices (Karl, 2026-12-13: "we'll make the variants for other system software" ; 2026-12-25: "code them all, and I'll pick the best later")
//
// A system that asks for less motion has it set down where it stays, and taken away, and not flown
const LEADER = { omega: 132, zeta: 0.92 }
const SMEAR = 0.032
const SLICES = 4
const STEP = 1 / 960
const LONGEST = 2.4

// Every outline wound the same way round, so that where two of them overlap they are one shape and not one cut out of the other
const upright = ( polygon ) => {
	let area = 0
	polygon.forEach( ( [ x, y ], index ) => {
		const [ next_x, next_y ] = polygon[ ( index + 1 ) % polygon.length ]
		area += x * next_y - next_x * y
	} )
	return area < 0 ? [ ...polygon ].reverse() : polygon
}
const circle = ( cx, cy, radius, count = 32 ) => Array.from( { length: count }, ( _, index ) => [ cx + radius * Math.cos( 2 * Math.PI * index / count ), cy + radius * Math.sin( 2 * Math.PI * index / count ) ] )
// The macOS arrow and the hand are in points, as the files of the system give them, their hot spots as the info.plist beside each gives them (the tip of the arrow inside its outline, the tip of the finger), at the scale given
const SHAPES = {
	macos: { hot: [ 5, 5 ], scale: 1, width: 0, join: "miter", polygons: [ [
			[ 4, 2.41 ], [ 4, 18.42 ], [ 7.22, 15.29 ], [ 9.48, 20.63 ], [ 13.09, 19.1 ], [ 10.98, 14.03 ], [ 15.59, 14.03 ]
		] ] },
	hand: { hot: [ 13, 8 ], scale: 1.5, width: 0, join: "round", polygons: [ [
			[ 12.3, 8.11 ], [ 12.73, 8.14 ], [ 13.14, 8.3 ], [ 13.36, 8.45 ], [ 13.73, 8.89 ], [ 13.98, 9.33 ],
			[ 14.39, 10.33 ], [ 14.64, 11.39 ], [ 14.77, 12.27 ], [ 14.83, 12.33 ], [ 15.05, 12.11 ], [ 15.48, 11.92 ],
			[ 15.86, 11.86 ], [ 16.48, 11.89 ], [ 16.77, 11.98 ], [ 17.14, 12.2 ], [ 17.45, 12.52 ], [ 17.58, 12.73 ],
			[ 17.92, 12.39 ], [ 18.39, 12.17 ], [ 18.8, 12.11 ], [ 19.52, 12.14 ], [ 20.02, 12.36 ], [ 20.42, 12.73 ],
			[ 20.58, 13.02 ], [ 20.73, 13.48 ], [ 20.92, 13.33 ], [ 21.36, 13.14 ], [ 21.98, 13.11 ], [ 22.52, 13.33 ],
			[ 22.8, 13.61 ], [ 22.98, 13.95 ], [ 23.08, 14.33 ], [ 23.11, 14.77 ], [ 23.11, 16.33 ], [ 22.89, 18.39 ],
			[ 22.7, 19.02 ], [ 22.36, 19.77 ], [ 22.11, 20.17 ], [ 21.3, 21.2 ], [ 20.98, 21.77 ], [ 20.89, 22.23 ],
			[ 20.89, 23.14 ], [ 20.98, 23.48 ], [ 20.98, 23.8 ], [ 20.86, 23.95 ], [ 20.7, 24.02 ], [ 20.08, 24.08 ],
			[ 19.3, 24.05 ], [ 18.92, 23.86 ], [ 18.42, 23.3 ], [ 18.05, 22.77 ], [ 17.55, 23.48 ], [ 17.17, 23.86 ],
			[ 16.83, 24.05 ], [ 16.2, 24.11 ], [ 14.52, 24.11 ], [ 13.36, 24.05 ], [ 13.17, 23.8 ], [ 13.2, 22.89 ],
			[ 13.11, 22.67 ], [ 11.98, 21.64 ], [ 11.02, 20.58 ], [ 9.77, 18.55 ], [ 8.58, 17.08 ], [ 8.2, 16.45 ],
			[ 8.08, 16.05 ], [ 8.08, 15.64 ], [ 8.23, 15.02 ], [ 8.61, 14.52 ], [ 8.86, 14.33 ], [ 9.27, 14.14 ],
			[ 9.55, 14.08 ], [ 10.02, 14.08 ], [ 10.55, 14.23 ], [ 11.33, 14.73 ], [ 11.98, 15.39 ], [ 12.02, 15.36 ],
			[ 11.8, 14.27 ], [ 11.52, 13.33 ], [ 11.08, 11.45 ], [ 10.95, 10.64 ], [ 10.92, 9.83 ], [ 11.05, 9.05 ],
			[ 11.3, 8.58 ], [ 11.77, 8.23 ]
		] ] },
	// those of the other systems, drawn from nothing: the arrows of Windows, of Linux, whose distributions a browser doesn't tell apart, and of Android with a mouse, and the circle of an iPad with one
	windows: { hot: [ 3, 3 ], width: 0, join: "miter", polygons: [ [ [ 3, 3 ], [ 3, 20 ], [ 7.2, 15.9 ], [ 10.2, 22.9 ], [ 12.9, 21.7 ], [ 9.9, 14.9 ], [ 15.1, 14.7 ] ] ] },
	android: { hot: [ 3.2, 3.2 ], width: 1.2, join: "round", polygons: [ [ [ 3.2, 3.2 ], [ 3.2, 18.4 ], [ 6.5, 15.2 ], [ 8.9, 20.4 ], [ 10.9, 19.5 ], [ 8.6, 14.3 ], [ 12.8, 14.1 ] ] ] },
	linux: { hot: [ 3, 3 ], width: 0, join: "miter", polygons: [ [ [ 3, 3 ], [ 3, 21.4 ], [ 7.5, 17.2 ], [ 10.3, 23.8 ], [ 12.8, 22.8 ], [ 10, 16.2 ], [ 15.8, 16 ] ] ] },
	ios: { hot: [ 14, 14 ], width: 0, join: "round", polygons: [ circle( 14, 14, 7.5 ) ] }
}

Object.values( SHAPES ).forEach( ( shape ) => { shape.polygons = shape.polygons.map( upright ) } )

export default class extends Controller {
	static values = { shapes: String }

	connect() {
		this.state = "hidden"
		this.frame = null
		if ( document.documentElement.hasAttribute( "data-turbo-preview" ) ) return
		this.toggle = this.element.querySelector( "#theme_toggle" )
		if ( !this.toggle ) return
		this.kind = this.chooseKind()
		this.reduced = window.matchMedia( "(prefers-reduced-motion: reduce)" ).matches
		this.boundFollow = () => this.follow()
		this.boundPlace = () => this.place()
		this.boundTick = ( now ) => this.tick( now )
		this.observer = new MutationObserver( this.boundFollow )
		this.observer.observe( document.body, { attributes: true, attributeFilter: [ "class" ] } )
		this.searchObserver = new MutationObserver( this.boundFollow )
		this.searchObserver.observe( this.element, { attributes: true, attributeFilter: [ "class" ] } )
		this.themeObserver = new MutationObserver( () => this.retarget() )
		this.themeObserver.observe( document.documentElement, { attributes: true, attributeFilter: [ "data-theme" ] } )
		window.addEventListener( "resize", this.boundPlace, { passive: true } )
		this.follow()
	}

	disconnect() {
		this.stop()
		if ( this.observer ) this.observer.disconnect()
		if ( this.searchObserver ) this.searchObserver.disconnect()
		if ( this.themeObserver ) this.themeObserver.disconnect()
		window.removeEventListener( "resize", this.boundPlace )
		if ( this.hint ) this.hint.remove()
		this.hint = null
	}

	// The shape of what is drawn: the hand for a visitor whose pointer doesn't hover, and for the others the arrow of macOS, or, once Karl has picked it from the back end, that of their own system
	chooseKind() {
		// return window.matchMedia( "(hover: hover) and ( pointer: fine )" ).matches ? "macos" : "hand"
		if ( !window.matchMedia( "(hover: hover) and ( pointer: fine )" ).matches ) return "hand"
		if ( this.shapesValue !== "system" ) return "macos"
		const agent = navigator.userAgent
		const platform = ( navigator.userAgentData && navigator.userAgentData.platform ) || navigator.platform || ""
		// an iPad says it is a Mac, but no Mac has a screen that is touched
		if ( /iPad|iPhone|iPod/.test( agent ) || ( /Mac/.test( platform ) && navigator.maxTouchPoints > 1 ) ) return "ios"
		if ( /Android/.test( agent ) ) return "android"
		if ( /Win/.test( platform ) || /Windows/.test( agent ) ) return "windows"
		if ( /Mac/.test( platform ) || /Macintosh|Mac OS X/.test( agent ) ) return "macos"
		return "linux"
	}

	// Shut, and no search over it, the drawer wants the cursor beside the light switch; out, or the search open, it wants it gone
	follow() {
		const closed = document.body.classList.contains( "nav_closed" ) && !this.element.classList.contains( "search_open" )
		if ( closed ) this.arrive()
		else this.leave()
	}

	arrive() {
		if ( this.state === "arriving" || this.state === "resting" ) return
		this.build()
		this.stop()
		this.to = this.restPoint()
		if ( this.reduced ) return this.setDown()
		const root = document.documentElement
		this.launch( { x: root.clientWidth + 30, y: -30 }, "arriving" )
	}

	leave() {
		if ( this.state === "hidden" || this.state === "leaving" ) return
		if ( this.reduced || !this.hint ) return this.vanish()
		const arriving = this.state === "arriving"
		const at = arriving ? this.lead : this.to
		const from = { x: at.x, y: at.y }
		this.to = { x: -50, y: window.innerHeight + 50 }
		this.launch( from, "leaving", arriving ? { lead: this.lead, history: this.history } : null )
	}

	vanish() {
		this.stop()
		this.state = "hidden"
		if ( this.hint ) this.hint.dataset.state = "hidden"
	}

	stop() {
		if ( this.frame ) cancelAnimationFrame( this.frame )
		this.frame = null
	}

	// The element: a layer of the window's size, on which one shape is drawn, in one path, so that what is blended with the page is the whole of it once; and, for the hand, a place of its own at the fingertip, where the ring spreads from
	build() {
		if ( this.hint ) return
		const shape = SHAPES[ this.kind ]
		const [ hotX, hotY ] = shape.hot
		const scale = shape.scale || 1
		this.cloud = shape.polygons.map( ( polygon ) => polygon.map( ( [ x, y ] ) => ( { x: ( x - hotX ) * scale, y: ( y - hotY ) * scale } ) ) )
		this.hint = document.createElement( "div" )
		this.hint.id = "cursor_hint"
		this.hint.dataset.state = "hidden"
		this.hint.setAttribute( "aria-hidden", "true" )
		this.hint.innerHTML = `<svg class="hint_smear" aria-hidden="true" focusable="false"><path stroke-width="${ shape.width }" stroke-linejoin="${ shape.join }"/></svg>`
		this.path = this.hint.querySelector( "path" )
		this.fingertip = null
		if ( this.kind === "hand" ) {
			this.fingertip = this.hint.appendChild( document.createElement( "span" ) )
			this.fingertip.className = "hint_fingertip"
			this.fingertip.innerHTML = `<i class="hint_ripple"></i>`
		}
		document.body.appendChild( this.hint )
	}

	// Where the tip of the pointer, or the fingertip, comes to rest: on the centre of the knob of the light switch, which is in the top half of the switch while the appearance is the light one and in the bottom half while it is the dark one
	restPoint() {
		const box = this.toggle.getBoundingClientRect()
		const theme = document.documentElement.dataset.theme
		const dark = theme ? theme === "dark" : window.matchMedia( "(prefers-color-scheme: dark)" ).matches
		return { x: box.left + box.width / 2, y: box.top + box.height * ( dark ? 3 : 1 ) / 4 }
	}

	// The knob goes up or down when the appearance changes, and the cursor goes with it, in a jump of its own, smear and all; one that is still coming in, or has blinked out for good, is only given its new place
	retarget() {
		if ( !this.hint ) return
		const to = this.restPoint()
		if ( this.state === "arriving" ) {
			this.to = to
			return
		}
		if ( this.state !== "resting" || Math.hypot( to.x - this.to.x, to.y - this.to.y ) < 0.5 ) return
		const from = { x: this.to.x, y: this.to.y }
		this.to = to
		if ( this.reduced || window.getComputedStyle( this.hint ).visibility === "hidden" ) return this.settle()
		this.launch( from, "arriving" )
	}

	place() {
		if ( !this.hint ) return
		if ( this.state === "resting" ) {
			this.to = this.restPoint()
			this.settle()
		} else if ( this.state === "arriving" ) {
			this.to = this.restPoint()
		}
	}

	// The shape drawn whole, its tip at the place, the ring's place, which is the fingertip, with it
	settle() {
		this.draw( [ this.to ] )
		if ( this.fingertip ) this.fingertip.style.transform = `translate( ${ this.to.x.toFixed( 2 ) }px, ${ this.to.y.toFixed( 2 ) }px )`
	}

	setDown() {
		this.settle()
		this.state = "resting"
		this.hint.dataset.state = "resting"
	}

	// The flight, in or out. The cursor is a spring let go at rest at its start and as fast for it as the cursor of Vim is, hardly under-damped, a pixel or two past its place and back on the longest flight; what is drawn is its shape swept along the places it was in during the last SMEAR seconds, in one solid piece, which is
	// as long as the cursor has gone in that time: drawn out while the speed is great, and drawn in, the back of it let go late and catching up, as the speed falls. One that is taken out in the middle of coming in goes on from where it is, at the speed it has, and from the places it has been
	launch( from, state, carry = null ) {
		if ( carry ) {
			this.lead = carry.lead
			this.history = carry.history
		} else {
			this.lead = { x: from.x, y: from.y, vx: 0, vy: 0 }
			this.clock = 0
			this.history = [ { t: 0, x: from.x, y: from.y } ]
		}
		this.elapsed = 0
		this.last = null
		this.state = state
		this.hint.dataset.state = "flying"
		this.sweep()
		this.stop()
		this.frame = requestAnimationFrame( this.boundTick )
	}

	tick( now ) {
		if ( !this.lead ) return
		const dt = this.last === null ? 0 : Math.min( ( now - this.last ) / 1000, 1 / 20 )
		this.last = now
		for ( let left = dt; left > 0; left -= STEP ) this.integrate( Math.min( left, STEP ) )
		this.elapsed += dt
		this.sweep()
		if ( this.state === "leaving" ? ( this.gone || this.elapsed > LONGEST ) : ( this.atRest() || this.elapsed > LONGEST ) ) return this.state === "leaving" ? this.vanish() : this.land()
		this.frame = requestAnimationFrame( this.boundTick )
	}

	integrate( h ) {
		this.spring( this.lead, this.to, LEADER, h )
		this.clock += h
		this.history.push( { t: this.clock, x: this.lead.x, y: this.lead.y } )
		while ( this.history.length > 2 && this.history[ 1 ].t <= this.clock - SMEAR ) this.history.shift()
	}

	spring( body, to, { omega, zeta }, h ) {
		body.vx += ( omega * omega * ( to.x - body.x ) - 2 * zeta * omega * body.vx ) * h
		body.vy += ( omega * omega * ( to.y - body.y ) - 2 * zeta * omega * body.vy ) * h
		body.x += body.vx * h
		body.y += body.vy * h
	}

	// Where the cursor was at a time, between the places it has been
	sample( time ) {
		const history = this.history
		if ( time <= history[ 0 ].t ) return history[ 0 ]
		for ( let index = history.length - 1; index > 0; index-- ) {
			const earlier = history[ index - 1 ]
			if ( time >= earlier.t ) {
				const later = history[ index ]
				const span = later.t - earlier.t
				const part = span > 0 ? Math.min( 1, ( time - earlier.t ) / span ) : 1
				return { x: earlier.x + ( later.x - earlier.x ) * part, y: earlier.y + ( later.y - earlier.y ) * part }
			}
		}
		return history[ 0 ]
	}

	// At rest: the cursor itself to half a pixel and almost still, and the places it was in during the last SMEAR seconds, which the back of the shape is swept from, within a third of a pixel of it: the shape is whole
	atRest() {
		const lead = this.lead
		if ( Math.hypot( lead.x - this.to.x, lead.y - this.to.y ) > 0.5 || Math.hypot( lead.vx, lead.vy ) > 8 ) return false
		const since = this.clock - SMEAR
		const back = this.sample( since )
		if ( Math.hypot( back.x - lead.x, back.y - lead.y ) > 0.3 ) return false
		return this.history.every( ( at ) => at.t < since || Math.hypot( at.x - lead.x, at.y - lead.y ) < 0.3 )
	}

	// The shape swept along the places the cursor was in during the last SMEAR seconds: the places, oldest first, and, while they lie on a line and in order along it, no more of them than the first and the last, which is all that is needed to draw what lies between
	sweep() {
		const places = Array.from( { length: SLICES + 1 }, ( _, index ) => this.sample( this.clock - SMEAR * ( 1 - index / SLICES ) ) )
		this.draw( this.straight( places ) ? [ places[ 0 ], places[ places.length - 1 ] ] : places )
	}

	straight( places ) {
		const first = places[ 0 ]
		const last = places[ places.length - 1 ]
		const dx = last.x - first.x
		const dy = last.y - first.y
		const length = Math.hypot( dx, dy )
		if ( length < 0.01 ) return places.every( ( at ) => Math.hypot( at.x - first.x, at.y - first.y ) < 0.01 )
		let along = 0
		return places.every( ( at ) => {
			const off = ( ( at.x - first.x ) * -dy + ( at.y - first.y ) * dx ) / length
			const reach = ( ( at.x - first.x ) * dx + ( at.y - first.y ) * dy ) / length
			const fine = Math.abs( off ) < 0.5 && reach >= along - 0.05 && reach <= length + 0.05
			along = reach
			return fine
		} )
	}

	// The shape at each of the places given, oldest first, in one path, and, for each edge of it, the parallelogram that edge draws going from one place to the next. All of them are wound the same way round, so that where they overlap they are one shape and not one cut out of
	// another; between two places that are the same there is nothing to draw but the shape. And whether all of it is out of the window yet, past the left edge or under the bottom one
	draw( places ) {
		let path = ""
		let out = true
		const bottom = window.innerHeight + 2
		this.cloud.forEach( ( polygon ) => {
			places.forEach( ( at, index ) => {
				polygon.forEach( ( vertex, position ) => {
					const x = at.x + vertex.x
					const y = at.y + vertex.y
					path += ( position === 0 ? "M" : "L" ) + x.toFixed( 2 ) + " " + y.toFixed( 2 )
					if ( x >= -2 && y <= bottom ) out = false
				} )
				path += "Z"
				if ( index === 0 ) return
				const before = places[ index - 1 ]
				const dx = at.x - before.x
				const dy = at.y - before.y
				if ( Math.abs( dx ) + Math.abs( dy ) < 0.01 ) return
				polygon.forEach( ( vertex, position ) => {
					const next = polygon[ ( position + 1 ) % polygon.length ]
					const ax = before.x + vertex.x
					const ay = before.y + vertex.y
					const bx = before.x + next.x
					const by = before.y + next.y
					const turn = ( bx - ax ) * dy - ( by - ay ) * dx
					if ( Math.abs( turn ) < 0.0001 ) return
					const corners = turn > 0 ? [ [ ax, ay ], [ bx, by ], [ bx + dx, by + dy ], [ ax + dx, ay + dy ] ] : [ [ ax, ay ], [ ax + dx, ay + dy ], [ bx + dx, by + dy ], [ bx, by ] ]
					path += corners.map( ( [ x, y ], corner ) => ( corner === 0 ? "M" : "L" ) + x.toFixed( 2 ) + " " + y.toFixed( 2 ) ).join( "" ) + "Z"
				} )
			} )
		} )
		this.path.setAttribute( "d", path )
		this.gone = out
	}

	// It has come to rest: drawn whole, still in negative, and, for the hand, the ring spread from the fingertip
	land() {
		this.stop()
		this.settle()
		this.state = "resting"
		this.hint.dataset.state = "resting"
		if ( this.fingertip ) {
			const ripple = this.fingertip.querySelector( ".hint_ripple" )
			if ( ripple ) { ripple.classList.remove( "tap" ); void ripple.offsetWidth; ripple.classList.add( "tap" ) }
		}
	}
}

//	cursor_hint_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
