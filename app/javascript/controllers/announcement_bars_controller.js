import { Controller } from "@hotwired/stimulus"

// The announcement bars, drawn (Karl, 2026-12-26: "I'd like such a stretching to sort of pass through the text sideways with an horizontal bump like a wave. And I want the background announcement text pattern line to be distorted slightly, slightly randomly curved"): the lines their text runs on are the contour lines of a relief drawn at random, seen from above, each curved a
// little differently from those beside it and never meeting them; and they are swelled, at random too ("The announcement bars are swelled, right. That's the verb.", "And randomly on top of that."): swells go through each of them, from the left to the right, as high, as long and as far from one another as it happens. A swell acts on the letters themselves, not on the way they are seen
// ("a lensing effect to the object instead of the observer"), as the width of a variable font does, that of Letters from Sweden's Inline Variable, which it was asked for after: at its crest a letter is swelled, its strokes more than its counters, and those round it give it the room, so that the text is where it was once the swell has gone by.
// What is said, and how far along each bar begins, are read in the page (_announcement_bars.html.erb), and the type, the size, the pace, the slant and the color of it all in the stylesheet (announcement_bars.css). Where there are no scripts, or no WebGL, there is nothing to be seen
// Lengths are in ems, an em being the size of the letters, and times in seconds, but where it is said otherwise

// the swells: at the crest of the highest, a letter is 1.72 times as wide as it was, and those round it .78, as in the model they were asked for with
const SWELL = {
	HIGH: [ .6, .97 ], // what is added at the crest, for 1 that was there
	LONG: [ 1.25, 2.1 ], // half of the length that is swelled
	APART: 14, // from one crest to the next, on the average
	STRAY: 6 // and how much more than that, or less, at most
}
const SWELLS = 8 // to a bar, at once
const REACH = 4 // how far from its crest a swell takes the room it gives, for 1 that is half of its length
const SPEED = .37 // a letter takes 3.4 seconds at least to be swelled, and as many to be itself again, as in the foundry's own specimen
const SIDE = 1.1 // how far to the left of the middle of the window a bar begins, for 1 that is the longer side of it
// the relief: the length of each of its undulations, along the lines, and its height, how much they change, all together, from one line to the next, which is less than what is between two lines, and by how many degrees the lines of a window are to bend, on the average, for them to be seen to
const UNDULATIONS = [ [ 7.3, .16 ], [ 10.9, .2 ], [ 15.1, .21 ], [ 21.7, .22 ] ]
const DRIFT = .22
const BEND = 23
// and what each line has of its own on top of that (Karl, 2026-12-26: "Then curve the path of the text slightly differently, only within a small margin, from line to line."): the length of each of its undulations, and its height, the margin being all of these together
const OWN = [ [ 5.3, .045 ], [ 7.9, .05 ], [ 11.9, .055 ] ]
const AIR = .04 // what a letter leaves to those of the lines beside it, over and under it together, unless it is too tall for that
const COLUMNS = 16 // that a letter is swelled by
const LOOSE = .3 // how much one with no ink is swelled, for 1 where a stroke is as tall as a capital
const SHEET = 8 // the width of the sheet the letters are inked on
const MARGIN = .06 // round each of them
const FINEST = 256 // pixels to the em on it, at most
const FRAME = 12 // milliseconds, at least, from one frame to the next, whatever the screen's own rate

const VERTEX = `
	precision highp float;

	#define PI 3.14159265
	#define UNDULATIONS ${ UNDULATIONS.length }
	#define SWELLS ${ SWELLS }
	#define REACH ${ REACH.toFixed( 2 ) }
	#define ALONG vec3( ${ OWN.map( ( [ length ] ) => ( 2 * Math.PI / length ).toFixed( 4 ) ).join( ", " ) } )
	#define HEIGHTS vec3( ${ OWN.map( ( [ , height ] ) => height.toFixed( 4 ) ).join( ", " ) } )

	attribute vec3 letter; // where it begins in the text, how wide it is, and what it takes of what is between two lines
	attribute vec3 point; // how far from there, what share of the swelling is before it, and how high over the middle of the line
	attribute vec2 inked; // where it is on the sheet
	uniform vec4 relief[ UNDULATIONS ];
	uniform vec3 swells[ SWELLS ]; // where the crest of each is, what it adds there, and half of its length
	uniform vec2 line; // its height, and what of the text is in the middle of the window
	uniform vec3 turns[ 3 ]; // where its own undulations begin, after those of the line over it, and before those of the line under it
	uniform float apart; // from one line to the next
	uniform vec2 slant;
	uniform vec2 page;
	varying vec2 ink;

	// what a hump of that half-length has added from its middle to there
	float added( float away, float hump )
	{
		away = clamp( away, -hump, hump );
		return ( .5 * ( away + hump / PI * sin( PI * away / hump ) ) );
	}

	// where the swells have what was there
	float swelled( float there )
	{
		float place = there;

		for ( int i = 0; i < SWELLS; i++ )
		{
			float away = there - swells[ i ].x;

			place += swells[ i ].y * ( added( away, swells[ i ].z ) - added( away, REACH * swells[ i ].z ) / REACH );
		}
		return ( place );
	}

	// how high the relief is, and how steep, along the lines and across them
	vec3 ground( vec2 place )
	{
		vec3 sum = vec3( 0. );

		for ( int i = 0; i < UNDULATIONS; i++ )
		{
			float turn = dot( relief[ i ].xy, place ) + relief[ i ].z;

			sum += relief[ i ].w * vec3( sin( turn ), relief[ i ].xy * cos( turn ) );
		}
		return ( sum );
	}

	// how far from the relief's path a line goes there by itself, and how steeply
	vec2 strayed( float there, vec3 turn )
	{
		turn += ALONG * there;
		return ( vec2( dot( HEIGHTS, sin( turn ) ), dot( HEIGHTS * ALONG, cos( turn ) ) ) );
	}

	void main()
	{
		float begins = swelled( letter.x - line.y );
		float swelling = swelled( letter.x + letter.y - line.y ) - begins - letter.y;
		vec2 place = vec2( begins + point.x + swelling * point.y, line.x );
		vec2 own = strayed( place.x, turns[ 1 ] );
		float beside = apart + min( own.x - strayed( place.x, turns[ 0 ] ).x, strayed( place.x, turns[ 2 ] ).x - own.x ); // how far the closest of the two lines beside it is
		vec3 here;
		vec2 up;

		for ( int i = 0; i < 5; i++ )
			place.y = line.x + own.x + ground( place ).x;
		here = ground( place );
		up = normalize( vec2( here.y + own.y, here.z - 1. ) );
		place += up * point.z * min( 1., beside / min( letter.z, apart ) ) * up.y / ( here.z - 1. ); // as much lower as the lines of the relief are closer there, and lower still only if the line beside it has come too close for it
		place = vec2( place.x * slant.x - place.y * slant.y, place.x * slant.y + place.y * slant.x );
		gl_Position = vec4( place.x / page.x, -place.y / page.y, 0., 1. );
		ink = inked;
	}
`

const FRAGMENT = `
	precision mediump float;

	uniform sampler2D sheet;
	uniform sampler2D dye;
	varying vec2 ink;

	void main()
	{
		gl_FragColor = texture2D( dye, vec2( .5 ) ) * texture2D( sheet, ink ).a;
	}
`

export default class extends Controller {
	static values = { texts: Array, starts: Array }

	connect()
	{
		this.gl = this.element.getContext( "webgl", { antialias: false, depth: false, powerPreference: "low-power" } )
		this.still = matchMedia( "( prefers-reduced-motion: reduce )" )
		this.resize = this.resize.bind( this )
		this.step = this.step.bind( this )
		this.sheet = this.drop = this.dyed = null
		this.element.hidden = !this.gl || !this.program()
		if ( this.element.hidden )
			return
		this.colored = new MutationObserver( () => this.wake() ) // day or night
		this.sized = new ResizeObserver( this.resize )
		this.still.addEventListener( "change", this.resize )
		this.write()
	}

	disconnect()
	{
		this.stop()
		this.gl?.getExtension( "WEBGL_lose_context" )?.loseContext()
	}

	stop()
	{
		cancelAnimationFrame( this.frame )
		clearTimeout( this.sharpened )
		this.still.removeEventListener( "change", this.resize )
		this.colored?.disconnect()
		this.sized?.disconnect()
		this.colored = this.sized = null
	}

	// the system may take the graphics away from the page, and give them back (webglcontextrestored, which connects it again): nothing is seen in the meantime
	lose( event )
	{
		event.preventDefault()
		this.stop()
		this.element.hidden = true
	}

	program()
	{
		var gl = this.gl
		var program = gl.createProgram()

		;[ [ gl.VERTEX_SHADER, VERTEX ], [ gl.FRAGMENT_SHADER, FRAGMENT ] ].forEach( ( [ type, source ] ) => {
			var shader = gl.createShader( type )

			gl.shaderSource( shader, source )
			gl.compileShader( shader )
			gl.attachShader( program, shader )
		} )
		gl.linkProgram( program )
		if ( !gl.getProgramParameter( program, gl.LINK_STATUS ) )
			return ( false )
		gl.useProgram( program )
		gl.uniform1i( gl.getUniformLocation( program, "dye" ), 1 )
		gl.enable( gl.BLEND )
		gl.blendFunc( gl.ONE, gl.ONE_MINUS_SRC_ALPHA )
		this.uniforms = Object.fromEntries( [ "relief", "swells", "line", "turns", "apart", "slant", "page" ].map( ( name ) => [ name, gl.getUniformLocation( program, name ) ] ) )
		this.attributes = [ [ "letter", 3, 0 ], [ "point", 3, 12 ], [ "inked", 2, 24 ] ].map( ( [ name, size, offset ] ) => [ gl.getAttribLocation( program, name ), size, offset ] )
		return ( true )
	}

	// once its typefaces are there
	async write()
	{
		var style = getComputedStyle( this.element )
		var texts = this.textsValue.map( ( text ) => text.normalize().toUpperCase() )

		this.font = ( size ) => `${ style.fontWeight } ${ size }px ${ style.fontFamily }`
		await Promise.all( texts.map( ( text ) => document.fonts.load( this.font( 100 ), text ).catch( () => {} ) ) )
		if ( !this.sized )
			return
		this.compose( texts )
		this.colored.observe( document.documentElement, { attributes: true, attributeFilter: [ "data-theme" ] } )
		this.sized.observe( this.element )
	}

	// where each letter is in the text, all that is said being told once, one thing after another, and what each line says of itself
	compose( texts )
	{
		var gl = this.gl
		var pen = document.createElement( "canvas" ).getContext( "2d", { willReadFrequently: true } )
		var width = ( text ) => pen.measureText( text ).width / 1000
		var begins = []
		var points = []

		pen.font = this.font( 1000 )
		this.letters = []
		this.glyphs = new Map()
		this.length = 0
		texts.forEach( ( text ) => {
			var characters = [ ...text ]
			var edges = characters.map( ( character, i ) => this.length + width( characters.slice( 0, i + 1 ).join( "" ) ) - width( character ) )

			begins.push( this.length )
			this.length += width( text )
			characters.forEach( ( character, i ) => {
				if ( !character.trim() )
					return
				this.letters.push( { character: character, x: edges[ i ], width: ( edges[ i + 1 ] ?? this.length ) - edges[ i ] } )
				this.glyphs.set( character, { width: width( character ) } )
			} )
			this.length++ // the room the stylesheet leaves after it
		} )
		this.lines = this.startsValue.map( ( start, i ) => ( { begins: begins[ i % begins.length ] + start, way: i % 2 ? -1 : 1 } ) ) // one to the left, the next to the right
		this.lay( pen )
		this.letters.forEach( ( letter ) => this.point( letter, this.glyphs.get( letter.character ), points ) )
		gl.bindBuffer( gl.ARRAY_BUFFER, gl.createBuffer() )
		gl.bufferData( gl.ARRAY_BUFFER, new Float32Array( points ), gl.STATIC_DRAW )
		this.attributes.forEach( ( [ attribute, size, offset ] ) => {
			gl.enableVertexAttribArray( attribute )
			gl.vertexAttribPointer( attribute, size, gl.FLOAT, false, 32, offset )
		} )
	}

	// a place on the sheet for each character
	lay( pen )
	{
		var metrics = pen.measureText( [ ...this.glyphs.keys() ].join( "" ) )
		var x = 0

		this.capital = pen.measureText( "H" ).actualBoundingBoxAscent / 1000
		this.over = metrics.actualBoundingBoxAscent / 1000 + MARGIN
		this.tall = this.over + metrics.actualBoundingBoxDescent / 1000 + MARGIN
		this.down = 0
		this.glyphs.forEach( ( glyph, character ) => glyph.takes = this.takes( pen.measureText( character ) ) )
		this.glyphs.forEach( ( glyph, character ) => {
			glyph.across = glyph.width + 2 * MARGIN
			if ( SHEET < x + glyph.across )
			{
				x = 0
				this.down += this.tall
			}
			glyph.x = x
			glyph.y = this.down
			glyph.shares = this.shares( pen, character, glyph )
			x += glyph.across
		} )
		this.down += this.tall
	}

	// what a letter takes of what is between two lines: as much over the middle of its own as under it, and the air
	takes( ink )
	{
		return ( 2 * Math.max( ink.actualBoundingBoxAscent / 1000 - this.capital / 2, ink.actualBoundingBoxDescent / 1000 + this.capital / 2 ) + AIR )
	}

	// what share of its swelling is before each of a character's columns: a column is swelled as much as it is inked, so that the strokes take most of it, and the counters keep their width, or little more
	shares( pen, character, glyph )
	{
		var fine = 64
		var columns = Math.ceil( glyph.across * fine )
		var rows = Math.ceil( this.tall * fine )
		var inked = Array( columns + 2 ).fill( 0 )
		var shares = [ 0 ]
		var dots
		var place
		var i

		pen.canvas.width = columns
		pen.canvas.height = rows
		pen.font = this.font( fine )
		pen.fillText( character, MARGIN * fine, this.over * fine )
		dots = pen.getImageData( 0, 0, columns, rows ).data
		for ( i = 0; i < columns * rows; i++ )
			inked[ i % columns + 1 ] += dots[ 4 * i + 3 ] / 255 / ( this.capital * fine )
		for ( i = 0; i < columns; i++ )
		{
			place = Math.min( ( inked[ i ] + 2 * inked[ i + 1 ] + inked[ i + 2 ] ) / 4, 1 )
			shares.push( shares[ i ] + ( Math.abs( i + .5 - columns / 2 ) < glyph.width * fine / 2 ? LOOSE + ( 1 - LOOSE ) * place ** 2 : 0 ) )
		}
		return ( Array.from( { length: COLUMNS + 1 }, ( _, i ) => {
			var place = i / COLUMNS * columns
			var before = shares[ Math.floor( place ) ]

			return ( ( before + place % 1 * ( shares[ Math.ceil( place ) ] - before ) ) / shares[ columns ] )
		} ) )
	}

	// a letter is a strip of triangles, tied to the next by one that has no surface
	point( letter, glyph, points )
	{
		var push = ( i, y ) => points.push( letter.x, letter.width, glyph.takes, i / COLUMNS * glyph.across - MARGIN, glyph.shares[ i ], this.over - y - this.capital / 2, ( glyph.x + i / COLUMNS * glyph.across ) / SHEET, ( glyph.y + y ) / this.down )
		var i

		push( 0, 0 )
		for ( i = 0; i <= COLUMNS; i++ )
		{
			push( i, 0 )
			push( i, this.tall )
		}
		push( COLUMNS, this.tall )
	}

	// at random: the swells, what each line has of its own, and the relief, again, forty times at most, as long as the lines of the window hardly bend; the one they bend the most on is kept
	relieve()
	{
		var turn = () => 2 * Math.PI * Math.random()
		var drift = () => ( Math.random() < .5 ? -1 : 1 ) * ( 1 + Math.random() ) / 2 * DRIFT / UNDULATIONS.length
		var most = 0
		var tries
		var relief
		var bend

		this.luck = Math.random() // of the swells, and of the lines
		this.lines.forEach( ( line, bar ) => line.turns = [ -1, 0, 1 ].flatMap( ( beside ) => OWN.map( ( _, i ) => 2 * Math.PI * this.chance( bar + beside, i, 4 ) ) ) )
		for ( tries = 0; tries < 40 && most < BEND; tries++ )
		{
			relief = UNDULATIONS.map( ( [ length, height ] ) => [ 2 * Math.PI / length, drift() / height, turn(), height ] )
			bend = this.bend( relief )
			if ( bend < most )
				continue
			most = bend
			this.gl.uniform4fv( this.uniforms.relief, relief.flat() )
		}
	}

	// how many degrees there are, on a line, between where it is the flattest and where it is the steepest, in the window, and on the average of its lines, each counting for as much as is seen of it
	bend( relief )
	{
		var [ cos, sin ] = this.slant
		var sum = 0
		var seen = 0

		this.lines.forEach( ( line ) => {
			var slopes = []
			var x

			for ( x = -this.wide; x < this.wide; x += .5 )
				if ( Math.abs( x * cos - line.height * sin ) < this.page[ 0 ] && Math.abs( x * sin + line.height * cos ) < this.page[ 1 ] )
					slopes.push( Math.atan( relief.reduce( ( slope, [ along, across, turn, height ] ) => slope + height * along * Math.cos( along * x + across * line.height + turn ), 0 ) ) )
			if ( slopes.length )
				sum += ( Math.max( ...slopes ) - Math.min( ...slopes ) ) * slopes.length
			seen += slopes.length
		} )
		return ( sum / seen * 180 / Math.PI )
	}

	resize()
	{
		var gl = this.gl
		var style = getComputedStyle( this.element )
		var turn = parseFloat( style.getPropertyValue( "--announcement_slant" ) ) * Math.PI / 180
		var density = Math.min( this.density = window.devicePixelRatio, 2 )
		var width = this.element.clientWidth
		var height = this.element.clientHeight

		this.size = parseFloat( style.fontSize )
		this.pace = parseFloat( style.getPropertyValue( "--announcement_pace" ) )
		this.side = SIDE * Math.max( window.innerWidth, window.innerHeight ) / this.size
		this.slant = [ Math.cos( turn ), Math.sin( turn ) ]
		this.page = [ width / this.size / 2, height / this.size / 2 ]
		this.wide = this.page[ 0 ] * this.slant[ 0 ] + this.page[ 1 ] * Math.abs( this.slant[ 1 ] )
		this.high = this.page[ 1 ] * this.slant[ 0 ] + this.page[ 0 ] * Math.abs( this.slant[ 1 ] )
		this.apart = parseFloat( style.lineHeight ) / this.size
		this.lines.forEach( ( line, i ) => line.height = ( i - ( this.lines.length - 1 ) / 2 ) * this.apart )
		this.fine = Math.min( Math.round( this.size * density ), FINEST )
		this.element.width = Math.round( width * density )
		this.element.height = Math.round( height * density )
		gl.viewport( 0, 0, this.element.width, this.element.height )
		gl.uniform2fv( this.uniforms.slant, this.slant )
		gl.uniform2fv( this.uniforms.page, this.page )
		gl.uniform1f( this.uniforms.apart, this.apart )
		clearTimeout( this.sharpened )
		if ( !this.sheet )
		{
			this.relieve()
			this.ink()
		}
		else if ( this.fine !== this.inked )
			this.sharpened = setTimeout( () => { this.ink(); this.wake() }, 200 ) // once the window is no longer being resized
		this.wake()
	}

	// the letters, as fine as the screen shows them
	ink()
	{
		var pen = document.createElement( "canvas" ).getContext( "2d" )

		this.inked = this.fine
		pen.canvas.width = SHEET * this.fine
		pen.canvas.height = Math.ceil( this.down * this.fine )
		pen.setTransform( this.fine / 100, 0, 0, pen.canvas.height / this.down / 100, 0, 0 )
		pen.font = this.font( 100 )
		this.glyphs.forEach( ( glyph, character ) => pen.fillText( character, 100 * ( glyph.x + MARGIN ), 100 * ( glyph.y + this.over ) ) )
		this.print( this.sheet ||= this.gl.createTexture(), this.gl.TEXTURE0, this.gl.ALPHA, pen.canvas )
	}

	// a drop of the color the stylesheet gives them, whenever it changes: from day to night, or back, it goes as every color of the page does, in some frames
	dye()
	{
		var color = getComputedStyle( this.element ).color
		var pen

		if ( color === this.dyed )
			return
		pen = document.createElement( "canvas" ).getContext( "2d" )
		pen.canvas.width = pen.canvas.height = 1
		pen.fillStyle = this.dyed = color
		pen.fillRect( 0, 0, 1, 1 )
		this.print( this.drop ||= this.gl.createTexture(), this.gl.TEXTURE1, this.gl.RGBA, pen.canvas )
	}

	print( texture, unit, format, canvas )
	{
		var gl = this.gl

		gl.activeTexture( unit )
		gl.bindTexture( gl.TEXTURE_2D, texture )
		gl.texImage2D( gl.TEXTURE_2D, 0, format, format, gl.UNSIGNED_BYTE, canvas )
		gl.texParameteri( gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE )
		gl.texParameteri( gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE )
		gl.texParameteri( gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR )
	}

	// for a reader who has asked for no motion, no longer than the colors of the page take to change
	wake()
	{
		var now = performance.now()

		cancelAnimationFrame( this.frame )
		this.began ??= now
		this.awake = now + 1000
		this.last = -Infinity
		this.step( now )
	}

	step( now )
	{
		if ( this.density !== window.devicePixelRatio ) // on another screen
			return ( this.resize() )
		if ( !this.still.matches || now < this.awake )
			this.frame = requestAnimationFrame( this.step )
		if ( now - this.last < FRAME )
			return
		this.last = now
		this.draw( this.still.matches ? 0 : Math.max( 0, now - this.began ) / 1000 )
	}

	draw( time )
	{
		this.dye()
		this.gl.clear( this.gl.COLOR_BUFFER_BIT )
		this.lines.forEach( ( { height, begins, way, turns }, bar ) => {
			if ( this.high + 2 < Math.abs( height ) )
				return
			this.gl.uniform3fv( this.uniforms.swells, this.swells( bar, time * SPEED ) )
			this.gl.uniform3fv( this.uniforms.turns, turns )
			this.drawLine( height, this.side + begins + way * this.pace * time )
		} )
	}

	// the swells of a bar that are in the window, or near it, when they have gone that far: at random, but the same ones for as long as the page is there
	swells( bar, gone )
	{
		var between = ( [ least, most ], chance ) => least + ( most - least ) * chance
		var first = Math.floor( ( -this.wide - gone ) / SWELL.APART ) - 1

		return ( Array.from( { length: SWELLS }, ( _, i ) => [
			gone + SWELL.APART * ( first + i + this.chance( bar ) ) + SWELL.STRAY * ( this.chance( bar, first + i, 1 ) - .5 ),
			between( SWELL.HIGH, this.chance( bar, first + i, 2 ) ),
			between( SWELL.LONG, this.chance( bar, first + i, 3 ) )
		] ).flat() )
	}

	// from 0 to 1, at random, but the same whenever it is asked the same
	chance( ...what )
	{
		var much = Math.sin( what.reduce( ( sum, number ) => 12.9898 * sum + number, this.luck ) ) * 43758.5453

		return ( much - Math.floor( much ) )
	}

	// what is seen of the text, which is told over and over, on a line that has that much of it before the middle of the window
	drawLine( height, middle )
	{
		var gl = this.gl
		var from = middle - this.wide - 1.5
		var to = middle + this.wide + 1.5
		var turn
		var first
		var last

		for ( turn = Math.floor( from / this.length ) * this.length; turn < to; turn += this.length )
		{
			first = this.letters.findIndex( ( letter ) => from < turn + letter.x + letter.width )
			last = this.letters.findLastIndex( ( letter ) => turn + letter.x < to )
			if ( first < 0 || last < first )
				continue
			gl.uniform2f( this.uniforms.line, height, middle - turn )
			gl.drawArrays( gl.TRIANGLE_STRIP, first * ( 2 * COLUMNS + 4 ), ( last - first + 1 ) * ( 2 * COLUMNS + 4 ) )
		}
	}
}

//	announcement_bars_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
