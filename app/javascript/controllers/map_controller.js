import { Controller } from "@hotwired/stimulus"

const SIDE = 256 // of a picture of the ground
const GLIDE = 325 // milliseconds for the map to lose all but a third of its speed, once let go
const APPROACH = 90 // and for the scale to come as near to the one asked for
const CLIMB = 1.42 // how far a flight backs away from the ground to go far, the way people prefer it: Van Wijk and Nuij, "Smooth and efficient zooming and panning", 2003
const FLIGHT = .9 // how much of such a way is flown in a second
const SLACK = 4 // how far a hand moves before it is moving the map
const AROUND = 1 // pictures kept ready past the edges
const REACH = 180 // how far past them a mark still has its name in the view
const APART = 24 // from a pin that is open to the one next to it, at least

// The map: the ground is laid with the square pictures its servers give of the world, the marks are links. The middle of the view, from 0 to 1 across the world and down it, and the scale, the world being 2 to the power of it pictures wide, tell where everything goes
export default class extends Controller {
	static targets = [ "ground", "shadows", "marks", "mark", "hint" ]
	static values = { ground: Object, title: String }

	initialize()
	{
		this.places = []
	}

	connect()
	{
		// what this left on a page gone back to, which the browser kept as it was
		this.element.querySelectorAll( ".layer, .shadow, .mark:not( [ id ] )" ).forEach( ( left ) => left.remove() )
		this.quiet = matchMedia( "( prefers-reduced-motion: reduce )" )
		this.layers = this.groundValue.layers.map( ( layer ) => ( { ...layer, first: layer.first || 0, levels: new Map(), element: this.lay( layer.name ) } ) )
		this.view = { x: .5, y: .5, scale: 0 }
		this.speed = null
		this.goal = null
		this.flight = null
		this.moved = false // by the visitor: until then, the view follows the size of the window
		this.element.classList.add( "live" )
		this.measureNames()
		this.resize()
		this.sizes = new ResizeObserver( () => this.resize() )
		this.sizes.observe( this.element )
		if ( this.covered() )
			this.cover()
		document.fonts.ready.then( () => this.measureNames() || this.start() )
		this.draw()
	}

	disconnect()
	{
		this.sizes.disconnect()
		cancelAnimationFrame( this.frame )
		this.frame = null
		clearTimeout( this.hinted )
		this.release()
		this.layers.forEach( ( layer ) =>
		{
			layer.levels.forEach( ( level, name ) => this.drop( layer, name ) )
			layer.element.remove()
		} )
		this.layers = null
		this.element.classList.remove( "live" )
	}

	// a pin may come and go while the map is there: the back end puts them in and takes them out
	markTargetConnected( mark )
	{
		this.places.push( { mark: mark, marks: [ mark ], shadows: [], name: mark.querySelector( ".mark_name" ), x: Number( mark.style.getPropertyValue( "--x" ) ), y: Number( mark.style.getPropertyValue( "--y" ) ) } )
		this.renew()
	}

	markTargetDisconnected( mark )
	{
		var place = this.places.find( ( one ) => one.mark === mark )

		this.places = this.places.filter( ( one ) => one !== place )
		;[ ...place.marks, ...place.shadows ].forEach( ( one ) => one === mark || one.remove() )
		this.renew()
	}

	renew()
	{
		if ( !this.layers )
			return
		this.moved = true // the hand that does it is looking at this very part of the map
		this.measureNames()
		this.drawMarks()
		this.start()
	}

	lay( name )
	{
		var element = document.createElement( "div" )

		element.className = `layer ${ name }`
		this.groundTarget.append( element )
		return ( element )
	}

	measureNames()
	{
		this.places.forEach( ( place ) => Object.assign( place, { long: place.name.offsetWidth, high: place.name.offsetHeight, ball: this.ball( place.mark ) } ) )
		this.named = null
	}

	// the ball of a pin, by the measures of the stylesheet: where its middle is, over where the needle goes in, and half of its width
	ball( mark )
	{
		var style = getComputedStyle( mark.querySelector( ".pin" ) )
		var size = Number( getComputedStyle( mark ).getPropertyValue( "--size" ) )
		var half = parseFloat( style.width ) / 2

		return ( { y: size * ( half - parseFloat( style.height ) ), half: size * half } )
	}

	resize( opened = false, covered = this.covered() )
	{
		var before = [ this.width, this.window ]
		var world = SIDE * 2 ** this.view.scale
		var wider = this.element.clientWidth - this.width
		var taller = this.element.clientHeight - this.height

		this.width = this.element.clientWidth
		this.height = this.element.clientHeight
		this.window = innerHeight
		// a place that comes under the map, or next to it, or goes, takes from its room or gives it back: what is seen stays where it is. Behind a photograph nothing is, and the middle stays the middle
		if ( opened || ( !covered && before[ 0 ] === this.width && before[ 1 ] === this.window ) )
			this.view = this.keep( { ...this.view, x: this.view.x + wider / 2 / world, y: this.view.y + taller / 2 / world } )
		else
			this.view = this.moved ? this.keep( this.view ) : this.aim()
		this.start()
	}

	/*   w h e r e   t h e   v i e w   i s   */

	// no farther than the world being as high as the view: there is nothing over it nor under it, while around it, it begins again
	first()
	{
		return ( Math.log2( Math.max( this.height, 1 ) / SIDE ) )
	}

	keep( view )
	{
		var scale = Math.min( Math.max( view.scale, this.first() ), this.groundValue.last )
		var half = this.height / 2 / ( SIDE * 2 ** scale )

		return ( { x: view.x, y: Math.min( Math.max( view.y, half ), 1 - half ), scale: scale } )
	}

	// at the place that is open, or at all of them
	aim()
	{
		var open = this.places.find( ( place ) => place.mark.classList.contains( "open" ) )

		return ( open ? this.keep( { x: open.x, y: open.y, scale: Math.max( this.close( open ), this.view.scale ) } ) : this.whole() )
	}

	// as close as a place is looked at from, or closer, for its pin to be told from the one next to it
	close( place )
	{
		var ways = this.places.map( ( other ) => Math.hypot( other.x - place.x, other.y - place.y ) ).filter( ( way ) => 0 < way )

		return ( Math.max( this.groundValue.near, Math.log2( APART / SIDE / Math.min( ...ways ) ) ) )
	}

	// all of the places: the widest stretch of the world without any, wherever it is, is what is left out
	whole()
	{
		var across = this.places.map( ( place ) => place.x ).sort( ( a, b ) => a - b )
		var down = this.places.map( ( place ) => place.y )
		var gaps = across.map( ( x, i ) => ( i ? x - across[ i - 1 ] : x + 1 - across[ across.length - 1 ] ) )
		var widest = Math.max( ...gaps )
		var width = 1 - widest
		var top = Math.min( ...down )
		var height = Math.max( ...down ) - top
		var margin = Math.min( this.width, this.height ) / 6

		if ( this.places.length === 0 )
			return ( this.keep( { x: .5, y: .4, scale: 0 } ) )
		return ( this.keep( {
			x: across[ gaps.indexOf( widest ) ] + width / 2,
			y: top + height / 2,
			scale: Math.min( this.groundValue.near, Math.log2( Math.min( ( this.width - 2 * margin ) / width, ( this.height - 2 * margin ) / height ) / SIDE ) )
		} ) )
	}

	// what is under a point of the view stays under it, or under another one, whatever the scale becomes
	hang( view, point, scale, to = point )
	{
		var before = SIDE * 2 ** view.scale
		var after = SIDE * 2 ** Math.min( Math.max( scale, this.first() ), this.groundValue.last )

		return ( this.keep( { x: view.x + ( point.x - this.width / 2 ) / before - ( to.x - this.width / 2 ) / after, y: view.y + ( point.y - this.height / 2 ) / before - ( to.y - this.height / 2 ) / after, scale: scale } ) )
	}

	point( event )
	{
		var box = this.element.getBoundingClientRect()

		return ( { x: event.clientX - box.left - this.element.clientLeft, y: event.clientY - box.top - this.element.clientTop } )
	}

	/*   m o v i n g   */

	stop()
	{
		this.speed = null
		this.goal = null
		this.flight = null
	}

	// to a view, by the hand of the visitor
	move( view )
	{
		this.moved = true
		this.view = this.keep( view )
		this.start()
	}

	start()
	{
		if ( this.frame )
			return
		this.time = performance.now()
		this.frame = requestAnimationFrame( ( now ) => this.step( now ) )
	}

	step( now )
	{
		var lapse = Math.min( Math.max( now - this.time, 0 ), 100 )

		this.time = now
		this.frame = null
		if ( this.flight )
			this.fly( now )
		if ( this.goal )
			this.approach( lapse )
		if ( this.speed )
			this.glide( lapse )
		this.draw()
		if ( this.flight || this.goal || this.speed )
			this.frame = requestAnimationFrame( ( next ) => this.step( next ) )
	}

	glide( lapse )
	{
		var kept = Math.exp( -lapse / GLIDE )
		var world = SIDE * 2 ** this.view.scale

		this.view = this.keep( { x: this.view.x - this.speed.x * GLIDE * ( 1 - kept ) / world, y: this.view.y - this.speed.y * GLIDE * ( 1 - kept ) / world, scale: this.view.scale } )
		this.speed = { x: this.speed.x * kept, y: this.speed.y * kept }
		if ( Math.hypot( this.speed.x, this.speed.y ) < .01 )
			this.speed = null
	}

	approach( lapse )
	{
		var left = ( this.goal.scale - this.view.scale ) * Math.exp( -lapse / APPROACH )
		var done = Math.abs( left ) < .002 || this.quiet.matches

		this.view = this.hang( this.view, this.goal.point, done ? this.goal.scale : this.goal.scale - left )
		if ( done )
			this.goal = null
	}

	// the scale asked for: a step from the one asked for just before, if it isn't there yet
	zoom( step, point = { x: this.width / 2, y: this.height / 2 }, whole = false )
	{
		var scale = ( this.goal ? this.goal.scale : this.view.scale ) + step

		if ( whole )
			scale = step < 0 ? Math.ceil( scale - .01 ) : Math.floor( scale + .01 )
		this.stop()
		this.moved = true
		this.goal = { point: point, scale: Math.min( Math.max( scale, this.first() ), this.groundValue.last ) }
		this.start()
	}

	nearer()
	{
		this.zoom( 1, undefined, true )
	}

	farther()
	{
		this.zoom( -1, undefined, true )
	}

	// up, over and down, by the shortest way there is when going far and coming near cost the same
	flyTo( view )
	{
		var from = this.view
		var across = ( ( view.x - from.x + .5 ) % 1 + 1 ) % 1 - .5
		var away = Math.hypot( across, view.y - from.y )
		var wide = [ from.scale, view.scale ].map( ( scale ) => this.width / ( SIDE * 2 ** scale ) )
		var bend = wide.map( ( width, i ) => ( ( wide[ 1 ] ** 2 - wide[ 0 ] ** 2 + ( i ? -1 : 1 ) * CLIMB ** 4 * away ** 2 ) / ( 2 * width * CLIMB ** 2 * away ) ) )
		var turn = bend.map( ( b ) => Math.log( Math.sqrt( b * b + 1 ) - b ) )
		var straight = away * SIDE * 2 ** from.scale < 1
		var length = straight ? Math.abs( Math.log( wide[ 1 ] / wide[ 0 ] ) ) / CLIMB : ( turn[ 1 ] - turn[ 0 ] ) / CLIMB

		this.stop()
		if ( this.quiet.matches || length < .001 )
			this.view = view
		else
			this.flight = {
				from: from, to: view, begun: performance.now(), lasts: Math.min( Math.max( length / FLIGHT * 1000, 350 ), 3500 ),
				at: ( s ) => straight ? { gone: s, width: wide[ 0 ] * ( wide[ 1 ] / wide[ 0 ] ) ** s } : {
					gone: wide[ 0 ] / CLIMB ** 2 * ( Math.cosh( turn[ 0 ] ) * Math.tanh( CLIMB * s * length + turn[ 0 ] ) - Math.sinh( turn[ 0 ] ) ) / away,
					width: wide[ 0 ] * Math.cosh( turn[ 0 ] ) / Math.cosh( CLIMB * s * length + turn[ 0 ] )
				},
				across: across
			}
		this.start()
	}

	fly( now )
	{
		var t = Math.min( ( now - this.flight.begun ) / this.flight.lasts, 1 )
		var at = this.flight.at( t * t * ( 3 - 2 * t ) )

		if ( t === 1 )
		{
			this.view = this.keep( this.flight.to )
			this.flight = null
			return
		}
		this.view = this.keep( { x: this.flight.from.x + this.flight.across * at.gone, y: this.flight.from.y + ( this.flight.to.y - this.flight.from.y ) * at.gone, scale: Math.log2( this.width / SIDE / at.width ) } )
	}

	/*   b y   h a n d   */

	// whether the page has nothing to scroll: a finger, and the wheel, are the map's own then. The stylesheet says so
	alone()
	{
		return ( getComputedStyle( this.element ).touchAction === "none" )
	}

	// whether a photograph is in its stead: nothing that is done to that moves the map
	covered()
	{
		return ( this.element.querySelector( "#map_photo img" ) !== null )
	}

	// a mouse or a pen drags it, and so does a finger where the page stands still; elsewhere it scrolls the page, and two of them move the map
	hold( event )
	{
		var start = this.point( event )
		var trail = [ { ...start, time: event.timeStamp } ]
		var from = this.view // where it was when it was taken, for all that follows to be told from there
		var ears = new AbortController()

		if ( ( event.pointerType === "touch" && !this.alone() ) || !event.isPrimary || event.button !== 0 || event.target.closest( "button" ) || this.covered() )
			return
		this.release()
		this.stop()
		this.ears = ears
		this.dragged = false
		addEventListener( "pointermove", ( move ) =>
		{
			var point = this.point( move )
			var world = SIDE * 2 ** this.view.scale

			if ( !this.dragged && Math.hypot( point.x - start.x, point.y - start.y ) < SLACK )
				return
			this.dragged = true
			this.element.classList.add( "held" )
			trail = [ ...trail.filter( ( spot ) => move.timeStamp - spot.time < 80 ), { ...point, time: move.timeStamp } ]
			this.move( { x: from.x - ( point.x - start.x ) / world, y: from.y - ( point.y - start.y ) / world, scale: this.view.scale } )
		}, { signal: ears.signal } )
		for ( const name of [ "pointerup", "pointercancel" ] )
			addEventListener( name, ( up ) =>
			{
				this.release()
				if ( this.dragged && name === "pointerup" )
					this.throw( trail, up.timeStamp )
				this.start()
			}, { signal: ears.signal } )
	}

	release()
	{
		this.ears?.abort()
		this.element.classList.remove( "held" )
	}

	// it goes on at the speed it was let go at
	throw( trail, now )
	{
		var spots = trail.filter( ( spot ) => now - spot.time < 80 )
		var first = spots[ 0 ]
		var last = spots[ spots.length - 1 ]

		if ( this.quiet.matches || spots.length < 2 || last.time - first.time < 8 )
			return
		this.speed = { x: ( last.x - first.x ) / ( last.time - first.time ), y: ( last.y - first.y ) / ( last.time - first.time ) }
		this.start()
	}

	// a place the map was moved by isn't opened ; and the back end is told where in the world a click was, for a pin to go there
	choose( event )
	{
		if ( this.dragged && event.target.closest( ".mark" ) )
		{
			event.preventDefault()
			event.stopPropagation()
		}
		else if ( !this.dragged && !event.target.closest( "button, .mark" ) )
			this.dispatch( "spot", { detail: this.spot( this.point( event ) ) } )
		this.dragged = false
	}

	spot( point )
	{
		var world = SIDE * 2 ** this.view.scale
		var x = this.view.x + ( point.x - this.width / 2 ) / world
		var y = this.view.y + ( point.y - this.height / 2 ) / world

		return ( { latitude: Math.atan( Math.sinh( Math.PI * ( 1 - 2 * y ) ) ) * 180 / Math.PI, longitude: ( ( x % 1 + 1 ) % 1 ) * 360 - 180, x: ( x % 1 + 1 ) % 1, y: y } )
	}

	double( event )
	{
		if ( event.target.closest( "button, .mark" ) || this.covered() )
			return
		this.zoom( event.shiftKey ? -1 : 1, this.point( event ), true )
	}

	// two fingers brought together on a trackpad come here as a wheel turned with the control key held, which a wheel does too. Turned without it, it scrolls the page, or, where that stands still, comes nearer and goes farther, more slowly
	wheel( event )
	{
		var held = event.ctrlKey || event.metaKey

		if ( ( !held && !this.alone() ) || this.covered() )
			return
		event.preventDefault()
		this.zoom( Math.min( Math.max( -event.deltaY * [ 1, 16, 100 ][ event.deltaMode ] / ( held ? 70 : 200 ), -1 ), 1 ), this.point( event ) )
	}

	pinch( event )
	{
		var fingers = [ ...event.touches ].map( ( touch ) => this.point( touch ) )
		var middle
		var apart

		if ( this.covered() )
			return
		if ( fingers.length !== 2 )
		{
			if ( this.pinched && this.pinched.trail.length )
				this.throw( this.pinched.trail, event.timeStamp )
			this.pinched = null
			this.start()
			if ( event.type === "touchmove" && fingers.length === 1 && !this.alone() )
				this.tell()
			return
		}
		event.preventDefault()
		middle = { x: ( fingers[ 0 ].x + fingers[ 1 ].x ) / 2, y: ( fingers[ 0 ].y + fingers[ 1 ].y ) / 2 }
		apart = Math.max( Math.hypot( fingers[ 0 ].x - fingers[ 1 ].x, fingers[ 0 ].y - fingers[ 1 ].y ), 1 )
		if ( !this.pinched )
		{
			this.release()
			this.stop()
			this.hintTarget.classList.remove( "told" )
			this.pinched = { view: this.view, middle: middle, apart: apart, trail: [] }
			return
		}
		this.pinched.trail = [ ...this.pinched.trail.filter( ( spot ) => event.timeStamp - spot.time < 80 ), { ...middle, time: event.timeStamp } ]
		this.move( this.hang( this.pinched.view, this.pinched.middle, this.pinched.view.scale + Math.log2( apart / this.pinched.apart ), middle ) )
	}

	tell()
	{
		this.hintTarget.classList.add( "told" )
		clearTimeout( this.hinted )
		this.hinted = setTimeout( () => this.hintTarget.classList.remove( "told" ), 1200 )
	}

	press( event )
	{
		var steps = { ArrowLeft: [ 1, 0 ], ArrowRight: [ -1, 0 ], ArrowUp: [ 0, 1 ], ArrowDown: [ 0, -1 ] }[ event.key ]

		if ( event.target !== this.element || event.ctrlKey || event.metaKey || event.altKey || this.covered() )
			return
		if ( steps )
			this.push( steps )
		else if ( event.key === "+" || event.key === "=" )
			this.nearer()
		else if ( event.key === "-" )
			this.farther()
		else if ( event.key === "Home" )
			this.flyTo( this.whole() )
		else
			return
		event.preventDefault()
	}

	// a quarter of the view, at the speed that takes it there
	push( [ x, y ] )
	{
		var way = Math.min( this.width, this.height ) / 4

		this.goal = null
		this.flight = null
		if ( this.quiet.matches )
			this.move( { x: this.view.x - x * way / ( SIDE * 2 ** this.view.scale ), y: this.view.y - y * way / ( SIDE * 2 ** this.view.scale ), scale: this.view.scale } )
		else
		{
			this.speed = { x: x * way / GLIDE, y: y * way / GLIDE }
			this.move( this.view )
		}
	}

	// the place that was opened, from the map or from the list, or the whole map when it was closed
	open( event )
	{
		var title = document.createElement( "title" )
		var photo = this.element.querySelector( "#map_photo" )
		var card
		var mark

		if ( event.target.id === "map_photo" )
		{
			this.cover()
			this.photo?.scrollIntoView( { block: "nearest" } )
		}
		if ( event.target.id !== "map_place" )
			return
		// a photograph in the stead of the map was one of the place that was open until then
		photo?.removeAttribute( "src" )
		photo?.replaceChildren()
		this.photo = null
		card = event.target.querySelector( "[data-mark]" )
		mark = card && this.markTargets.find( ( one ) => one.id === card.dataset.mark )
		this.places.forEach( ( place ) => this.turn( place, place.mark === mark, card?.querySelector( ".place_close" ) ) )
		this.resize( true )
		// another title, not another text in the same one, which the browser keeps with the page to go back to
		title.textContent = mark ? card.querySelector( "h1" ).textContent.trim() : this.titleValue
		document.head.querySelector( "title" ).replaceWith( title )
		this.moved = false
		this.measureNames()
		this.flyTo( this.aim() )
		if ( mark )
			this.element.scrollIntoView( { block: "nearest", behavior: this.quiet.matches ? "auto" : "smooth" } )
	}

	// a photograph has come in the stead of the map, or has gone. Its thumbnail stays in sight, whatever room its place has now, and leads where the cross does as long as it is there: it closes it too, as the entry of a place does that. Once it is closed, the keyboard goes on from its thumbnail
	cover()
	{
		var cross = this.element.querySelector( "#map_photo_close" )
		var photos = [ ...document.querySelectorAll( ".place_photos a" ) ]
		var photo = photos.find( ( link ) => link.href === location.href )

		this.resize( false, true )
		photos.filter( ( link ) => link.dataset.address ).forEach( ( link ) => link.setAttribute( "href", link.dataset.address ) )
		if ( photo && cross )
		{
			photo.dataset.address = photo.getAttribute( "href" )
			photo.setAttribute( "href", cross.getAttribute( "href" ) )
		}
		else if ( document.activeElement === document.body )
			this.photo?.focus( { preventScroll: true } )
		this.photo = photo || this.photo
	}

	// the name and the pin of the place that is open lead where its cross does, and close it (Karl, 2026-12-25: "Clicking the same map entry should function like the cancellation cross."), those of the others to their own
	turn( place, open, cross )
	{
		var name = document.getElementById( place.mark.id.replace( "mark_", "place_" ) )?.querySelector( "a" )

		;[ ...place.marks, ...place.shadows ].forEach( ( one ) => one.classList.toggle( "open", open ) )
		name?.setAttribute( "aria-expanded", open )
		;[ ...place.marks, name ].filter( ( link ) => link?.hasAttribute( "href" ) ).forEach( ( link ) =>
		{
			link.dataset.address ??= link.getAttribute( "href" )
			link.setAttribute( "href", open && cross ? cross.getAttribute( "href" ) : link.dataset.address )
		} )
	}

	/*   d r a w i n g   */

	draw()
	{
		var still = !this.flight && !this.goal && !this.pinched

		if ( still )
			this.view = this.fit( this.view )
		this.groundTarget.style.setProperty( "--over", still ? "0px" : `${ Math.ceil( devicePixelRatio ) / devicePixelRatio }px` )
		this.layers.forEach( ( layer ) => this.drawLayer( layer ) )
		this.drawMarks()
	}

	// at rest, a picture of the ground is as wide as a whole number of the screen's own dots, for the next one to begin right where it ends: nothing of the page is seen between two of them
	fit( view )
	{
		var level = Math.round( view.scale + Math.log2( devicePixelRatio ) )
		var side = SIDE * 2 ** ( view.scale - level ) * devicePixelRatio
		var scales = [ Math.round( side ), Math.ceil( side ), Math.floor( side ) ].map( ( whole ) => level + Math.log2( whole / SIDE / devicePixelRatio ) )
		var scale = scales.find( ( one ) => this.first() - 1e-9 < one && one < this.groundValue.last + 1e-9 )

		return ( scale === undefined || Math.abs( scale - view.scale ) < 1e-9 ? view : this.keep( { ...view, scale: scale } ) )
	}

	drawLayer( layer )
	{
		var sharp = this.groundValue.sharp ? Math.log2( devicePixelRatio ) : 0
		var number = Math.min( Math.max( Math.round( this.view.scale + sharp ), 0 ), layer.last )
		var dots = Math.round( SIDE * devicePixelRatio ) / devicePixelRatio // a picture's side by whole dots of the screen, for a browser not to round each of them off for itself
		var level = layer.levels.get( number )
		var count = 2 ** number
		var world = SIDE * 2 ** this.view.scale
		var side = world / count
		var left = Math.floor( ( this.view.x - this.width / 2 / world ) * count )
		var right = Math.floor( ( this.view.x + this.width / 2 / world ) * count )
		var top = Math.max( Math.floor( ( this.view.y - this.height / 2 / world ) * count ), 0 )
		var bottom = Math.min( Math.floor( ( this.view.y + this.height / 2 / world ) * count ), count - 1 )
		var whole = true
		var i
		var j

		if ( number < layer.first )
		{
			layer.levels.forEach( ( old, name ) => this.drop( layer, name ) )
			return
		}
		if ( level && level.side !== dots )
		{
			this.drop( layer, number )
			level = null
		}
		if ( !level )
		{
			level = { element: document.createElement( "div" ), pictures: new Map(), origin: { x: left, y: top }, side: dots }
			level.element.className = "level"
			level.element.style.setProperty( "--side", `${ dots }px` )
			layer.element.append( level.element )
			layer.levels.set( number, level )
		}
		for ( i = left; i <= right; i++ )
			for ( j = top; j <= bottom; j++ )
			{
				if ( !level.pictures.has( `${ i } ${ j }` ) )
					level.pictures.set( `${ i } ${ j }`, this.picture( layer, level, number, i, j ) )
				whole = whole && level.pictures.get( `${ i } ${ j }` ).come
			}
		level.pictures.forEach( ( picture, key ) =>
		{
			if ( picture.x < left - AROUND || right + AROUND < picture.x || picture.y < top - AROUND || bottom + AROUND < picture.y )
			{
				this.dropPicture( picture )
				level.pictures.delete( key )
			}
		} )
		layer.levels.forEach( ( one, name ) =>
		{
			var scale = world / 2 ** name / one.side

			// the pictures of the scale before stay under those of this one until these have all come
			if ( one !== level && whole )
			{
				this.drop( layer, name )
				return
			}
			one.element.style.zIndex = one === level ? 1 : 0
			one.element.style.transform = `translate( ${ this.sharp( this.width / 2 + ( one.origin.x / 2 ** name - this.view.x ) * world ) }px, ${ this.sharp( this.height / 2 + ( one.origin.y / 2 ** name - this.view.y ) * world ) }px ) scale( ${ scale } )`
		} )
	}

	// a picture of the ground, faded in when it has come
	picture( layer, level, number, x, y )
	{
		var count = 2 ** number
		var address = layer.address.replace( "{z}", number ).replace( "{x}", ( x % count + count ) % count ).replace( "{y}", y )
		var image = new Image()
		var picture = { element: layer.mask ? document.createElement( "div" ) : image, image: image, x: x, y: y, come: false }
		var come = ( there ) =>
		{
			picture.come = true
			if ( there && layer.mask )
				picture.element.style.maskImage = `url( "${ address }" )`
			picture.element.classList.toggle( "come", there )
			// what was kept under it may go
			setTimeout( () => this.element.isConnected && this.start(), 300 )
		}

		if ( layer.mask )
			image.crossOrigin = "anonymous"
		image.alt = ""
		image.draggable = false
		image.decoding = "async"
		image.onload = () => come( true )
		image.onerror = () => come( false )
		image.src = address
		picture.element.classList.add( "picture" )
		picture.element.style.left = `${ ( x - level.origin.x ) * level.side }px`
		picture.element.style.top = `${ ( y - level.origin.y ) * level.side }px`
		level.element.append( picture.element )
		return ( picture )
	}

	drop( layer, name )
	{
		var level = layer.levels.get( name )

		level.pictures.forEach( ( picture ) => this.dropPicture( picture ) )
		level.element.remove()
		layer.levels.delete( name )
	}

	// one that is still on its way is no longer waited for
	dropPicture( picture )
	{
		picture.image.onload = null
		picture.image.onerror = null
		picture.image.removeAttribute( "src" )
		picture.element.remove()
	}

	// a place has a mark, and its shadow, in each of the worlds side by side it is seen in
	drawMarks()
	{
		var world = SIDE * 2 ** this.view.scale
		var reach = ( this.width / 2 + REACH ) / world

		this.places.forEach( ( place ) =>
		{
			var first = Math.ceil( this.view.x - reach - place.x )
			var count = Math.max( Math.floor( this.view.x + reach - place.x ) - first + 1, 1 )

			while ( place.marks.length < count )
				place.marks.push( this.copy( place.mark ) )
			while ( place.shadows.length < count )
				place.shadows.push( this.shade( place.mark ) )
			while ( count < place.marks.length )
				place.marks.pop().remove()
			while ( count < place.shadows.length )
				place.shadows.pop().remove()
			place.marks.forEach( ( mark, i ) =>
			{
				mark.style.transform = `translate( ${ this.sharp( this.width / 2 + ( place.x + first + i - this.view.x ) * world ) }px, ${ this.sharp( this.height / 2 + ( place.y - this.view.y ) * world ) }px )`
				place.shadows[ i ].style.transform = mark.style.transform
			} )
		} )
		if ( this.named === null || .15 < Math.abs( this.named.scale - this.view.scale ) || ( this.named !== this.view && !this.goal && !this.flight && !this.speed && !this.pinched && !this.element.classList.contains( "held" ) ) )
			this.nameMarks( world )
	}

	copy( mark )
	{
		var copy = mark.cloneNode( true )

		copy.removeAttribute( "id" )
		copy.removeAttribute( "data-map-target" )
		return ( this.marksTarget.appendChild( copy ) )
	}

	shade( mark )
	{
		var shadow = document.createElement( "div" )

		shadow.className = "shadow"
		shadow.classList.toggle( "open", mark.classList.contains( "open" ) )
		return ( this.shadowsTarget.appendChild( shadow ) )
	}

	// The names that have room, the open place's first, then in the order of the list: to the right of the pin's ball, or else to its left, below the pin or above it, where the edge of the view doesn't cut them. That of a pin out of the view is on any side, and is looked at again once the map is still
	nameMarks( world )
	{
		var left = this.view.x * world - this.width / 2
		var top = this.view.y * world - this.height / 2
		var places = [ ...this.places ].sort( ( a, b ) => b.mark.classList.contains( "open" ) - a.mark.classList.contains( "open" ) )
		var meet = ( a, b ) =>
		{
			var turn = Math.round( ( a.left + a.right - b.left - b.right ) / 2 / world ) * world // around the world, the end is next to the beginning

			return ( b.left + turn < a.right && a.left < b.right + turn && b.top < a.bottom && a.top < b.bottom )
		}
		var taken = this.places.map( ( place ) => ( { left: place.x * world - place.ball.half, right: place.x * world + place.ball.half, top: place.y * world + place.ball.y - place.ball.half, bottom: place.y * world, of: place } ) )

		// the controls are over the names
		this.element.querySelectorAll( "button" ).forEach( ( button ) =>
		{
			var box = button.getBoundingClientRect()
			var map = this.element.getBoundingClientRect()

			taken.push( { left: left + box.left - map.left, right: left + box.right - map.left, top: top + box.top - map.top, bottom: top + box.bottom - map.top } )
		} )
		this.named = this.view
		places.forEach( ( place ) =>
		{
			var x = place.x * world
			var y = place.y * world
			var middle = y + place.ball.y
			var off = place.ball.half + 1
			var sides = {
				right: { left: x + off, right: x + off + place.long, top: middle - place.high / 2, bottom: middle + place.high / 2 },
				left: { left: x - off - place.long, right: x - off, top: middle - place.high / 2, bottom: middle + place.high / 2 },
				below: { left: x - place.long / 2, right: x + place.long / 2, top: y + 2, bottom: y + 2 + place.high },
				above: { left: x - place.long / 2, right: x + place.long / 2, top: middle - off - place.high, bottom: middle - off }
			}
			var free = Object.keys( sides ).filter( ( name ) => !taken.some( ( box ) => box.of !== place && meet( box, sides[ name ] ) ) )
			var turn = Math.round( this.view.x - place.x ) * world // in the world that is in the middle of the view
			var inside = ( box ) => left <= box.left + turn && box.right + turn <= left + this.width && top <= box.top && box.bottom <= top + this.height
			var outside = ( box ) => box.right + turn <= left || left + this.width <= box.left + turn || box.bottom <= top || top + this.height <= box.top
			var there = inside( { left: x, right: x, top: y, bottom: y } )
			var side = free.find( ( name ) => inside( sides[ name ] ) ) || ( there ? undefined : free.find( ( name ) => outside( sides[ name ] ) ) ) // one that has left the view takes its name along whole

			if ( !side && there && place.mark.classList.contains( "open" ) )
				side = Object.keys( sides ).find( ( name ) => inside( sides[ name ] ) ) || "right"
			place.marks.forEach( ( mark ) => { mark.dataset.name = side || "none" } )
			if ( side )
				taken.push( { ...sides[ side ], of: place } )
		} )
	}

	// on the screen's own dots
	sharp( length )
	{
		return ( Math.round( length * devicePixelRatio ) / devicePixelRatio )
	}
}

//	map_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
