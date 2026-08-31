// Colors that no color blindness merges, worked out in the browser from any theme's own (Karl, 2026-12-23: "on implémente les deux […] et puis on décide après"; the other way is in code.css, worked out beforehand)
//
// 1. what the eye's receptors catch of a color of the screen: Stockman and Sharpe 2000, the CIE's standard since 2006;
// 2. what is left of it without one of the three: Brettel, Viénot and Mollon 1997. Both come down to two matrices for each kind of color blindness and of screen, one on each side of a plane, from linear sRGB to XYZ;
// 3. how far apart two colors are when they are strokes as thin as those of letters, 1 being where half of the people see a difference: Szafir 2017;
// 4. then the fewest colors move, by as little as can be (CIEDE2000), until every pair is apart for every eye, on every ground.

const SRGB = [ [ .4123908, .3575843, .1804808 ], [ .212639, .7151687, .0721923 ], [ .0193308, .1191948, .9505322 ] ]
const WHITE = [ .9504559, 1, 1.0890578 ]
const SCREENS = {
	// a liquid crystal display, measured
	ordinary: {
		protan: { plane: [ 0.08247, 0.66226, -0.74473 ], above: [ [ 0.10186, 0.78066, 0.06793 ], [ 0.11117, 0.85342, 0.03542 ], [ 0.02005, 0.11822, 0.95079 ] ], below: [ [ 0.10475, 0.8038, 0.04191 ], [ 0.11211, 0.86098, 0.02691 ], [ 0.02004, 0.11816, 0.95085 ] ] },
		deutan: { plane: [ 0.25406, 0.54497, -0.79904 ], above: [ [ 0.24493, 0.58574, 0.11979 ], [ 0.26839, 0.63921, 0.0924 ], [ 0.02178, 0.11586, 0.95142 ] ], below: [ [ 0.24903, 0.59453, 0.1069 ], [ 0.26703, 0.63628, 0.09669 ], [ 0.02172, 0.11574, 0.95161 ] ] },
		tritan: { plane: [ 0.7961, -0.55511, -0.24099 ], above: [ [ 0.42642, 0.50269, 0.02134 ], [ 0.21067, 0.69484, 0.09449 ], [ 0.09037, 0.85369, 0.145 ] ], below: [ [ 0.37203, 0.54062, 0.0378 ], [ 0.21829, 0.68952, 0.09218 ], [ -0.18495, 1.04566, 0.22834 ] ] }
	},
	// wider primaries, as organic light-emitting diodes have
	wide: {
		protan: { plane: [ 0.08189, 0.6626, -0.74449 ], above: [ [ 0.10098, 0.77783, 0.07165 ], [ 0.11052, 0.85298, 0.0365 ], [ 0.02015, 0.11809, 0.95082 ] ], below: [ [ 0.10379, 0.80057, 0.04609 ], [ 0.11144, 0.86044, 0.02812 ], [ 0.02014, 0.11803, 0.95088 ] ] },
		deutan: { plane: [ 0.25211, 0.5465, -0.79861 ], above: [ [ 0.24324, 0.58585, 0.12137 ], [ 0.2674, 0.64127, 0.09133 ], [ 0.02223, 0.11529, 0.95154 ] ], below: [ [ 0.24728, 0.5946, 0.10858 ], [ 0.26609, 0.63844, 0.09547 ], [ 0.02216, 0.11514, 0.95176 ] ] },
		tritan: { plane: [ 0.79292, -0.56515, -0.22777 ], above: [ [ 0.42647, 0.50432, 0.01967 ], [ 0.21117, 0.6999, 0.08893 ], [ 0.09056, 0.86161, 0.1369 ] ], below: [ [ 0.36653, 0.54704, 0.03689 ], [ 0.21741, 0.69546, 0.08713 ], [ -0.21269, 1.07774, 0.22401 ] ] }
	}
}
const SEVERITIES = [ .2, .4, .5, .6, .7, .75, .8, .85, .9, .95, 1 ] // from almost ordinary sight to a receptor missing, closer and closer: two colors may be nearer in between than at either end
const APART = [ 17.7305, 15.4799, 20.4082 ] // what makes a difference of 1 between two of the thinnest strokes: in lightness, in red and green, in blue and yellow
const CONTRAST = 4.5
const MARGIN = .02 // for the rounding of the colors
const STEPS = 2500
const STARTS = 6

// colors: { name: [ red, green, blue ] } ; grounds: [ [ red, green, blue ] ] ; gives the colors that had to move, and nothing when they can't be told apart
export async function separate( colors, grounds, screen = "ordinary" )
{
	var eyes = [ see, ...Object.values( SCREENS[ screen ] ).flatMap( ( kind ) => SEVERITIES.map( ( severity ) => ( color ) => seeWithout( kind, severity, color ) ) ) ]
	var lights = grounds.map( ( ground ) => luminance( linear( ground ) ) )
	var names = Object.keys( colors )
	var looks = {}
	var least = {}
	var lost = []
	var found
	var best
	var i
	var j

	for ( i = 0; i < names.length; i++ )
		looks[ names[ i ] ] = look( colors[ names[ i ] ], eyes, lights )
	for ( i = 0; i < names.length; i++ )
	{
		for ( j = i + 1; j < names.length; j++ )
		{
			// what ordinary sight already merges only has to be no worse
			least[ `${ names[ i ] } ${ names[ j ] }` ] = least[ `${ names[ j ] } ${ names[ i ] }` ] = apart( looks[ names[ i ] ], looks[ names[ j ] ], 1 ) < 1 ? closest( looks[ names[ i ] ], looks[ names[ j ] ] ) : 1
			if ( closest( looks[ names[ i ] ], looks[ names[ j ] ] ) < least[ `${ names[ i ] } ${ names[ j ] }` ] )
				lost.push( [ names[ i ], names[ j ] ] )
		}
	}
	if ( lost.length === 0 )
		return ( {} )
	for ( i = 1; i <= names.length; i++ )
	{
		best = null
		for ( const moved of combinations( names, i ) )
		{
			if ( lost.some( ( pair ) => !moved.includes( pair[ 0 ] ) && !moved.includes( pair[ 1 ] ) ) )
				continue
			for ( j = 0; j < STARTS; j++ )
			{
				found = search( moved, colors, looks, least, eyes, lights, j + 1 )
				if ( found && ( !best || found.cost < best.cost ) )
					best = found
				await new Promise( ( resolve ) => setTimeout( resolve ) ) // the page goes on in between
			}
		}
		if ( best )
			return ( best.colors )
	}
	return ( {} )
}

// simulated annealing: the colors wander less and less, a step that costs more being taken less and less often
function search( moved, colors, looks, least, eyes, lights, seed )
{
	var names = Object.keys( colors )
	var now = Object.fromEntries( moved.map( ( name ) => [ name, colors[ name ] ] ) )
	var nowLooks = { ...looks }
	var best = null
	var random = () => ( seed = seed * 48271 % 2147483647 ) / 2147483647
	var bell = () => Math.sqrt( -2 * Math.log( random() || 1e-9 ) ) * Math.cos( 2 * Math.PI * random() )
	var cost = () =>
	{
		var missing = 0
		var movement = 0
		var a
		var b

		for ( a of moved )
		{
			movement += difference( looks[ a ].seen[ 0 ], nowLooks[ a ].seen[ 0 ] )
			missing += 2 * Math.max( 0, Math.min( CONTRAST, looks[ a ].contrast ) - nowLooks[ a ].contrast )
			for ( b of names )
				if ( a !== b && !( moved.includes( b ) && b < a ) )
					missing += Math.max( 0, least[ `${ a } ${ b }` ] + MARGIN - closest( nowLooks[ a ], nowLooks[ b ] ) )
		}
		return ( { total: movement + 400 * missing, missing: missing } )
	}
	var current = cost()
	var heat
	var name
	var before
	var beforeLook
	var next
	var i

	for ( i = 0; i < STEPS; i++ )
	{
		heat = 1 - i / STEPS
		name = moved[ Math.floor( random() * moved.length ) ]
		before = now[ name ]
		beforeLook = nowLooks[ name ]
		now[ name ] = before.map( ( value ) => Math.round( Math.min( 255, Math.max( 0, value + bell() * ( 1.5 + 40 * heat ) ) ) ) )
		nowLooks[ name ] = look( now[ name ], eyes, lights )
		next = cost()
		if ( next.total < current.total || random() < Math.exp( ( current.total - next.total ) / ( .05 + 12 * heat * heat ) ) )
			current = next
		else
		{
			now[ name ] = before
			nowLooks[ name ] = beforeLook
		}
		if ( current.missing === 0 && ( !best || current.total < best.cost ) )
			best = { cost: current.total, colors: { ...now } }
	}
	return ( best )
}

// a color as each eye sees it, and its contrast with the ground it is the least seen on
function look( color, eyes, lights )
{
	var light = linear( color )

	return ( { seen: eyes.map( ( eye ) => lab( eye( light ) ) ), contrast: Math.min( ...lights.map( ( ground ) => ratio( luminance( light ), ground ) ) ) } )
}

function closest( a, b )
{
	return ( apart( a, b, a.seen.length ) )
}

// how far apart two colors are for the eye that tells them apart the worst, among the first ones
function apart( a, b, count )
{
	var least = Infinity
	var i

	for ( i = 0; i < count; i++ )
		least = Math.min( least, Math.hypot( ( a.seen[ i ][ 0 ] - b.seen[ i ][ 0 ] ) / APART[ 0 ], ( a.seen[ i ][ 1 ] - b.seen[ i ][ 1 ] ) / APART[ 1 ], ( a.seen[ i ][ 2 ] - b.seen[ i ][ 2 ] ) / APART[ 2 ] ) )
	return ( least )
}

function see( color )
{
	return ( times( SRGB, color ) )
}

function seeWithout( kind, severity, color )
{
	var whole = see( color )
	var left = times( kind.plane[ 0 ] * color[ 0 ] + kind.plane[ 1 ] * color[ 1 ] + kind.plane[ 2 ] * color[ 2 ] < 0 ? kind.below : kind.above, color )

	return ( whole.map( ( value, i ) => value + severity * ( left[ i ] - value ) ) )
}

function times( matrix, vector )
{
	return ( matrix.map( ( row ) => row[ 0 ] * vector[ 0 ] + row[ 1 ] * vector[ 1 ] + row[ 2 ] * vector[ 2 ] ) )
}

function linear( color )
{
	return ( color.map( ( value ) => ( value /= 255 ) <= .04045 ? value / 12.92 : ( ( value + .055 ) / 1.055 ) ** 2.4 ) )
}

function luminance( light )
{
	return ( .2126 * light[ 0 ] + .7152 * light[ 1 ] + .0722 * light[ 2 ] )
}

function ratio( a, b )
{
	return ( ( Math.max( a, b ) + .05 ) / ( Math.min( a, b ) + .05 ) )
}

function lab( xyz )
{
	var [ x, y, z ] = xyz.map( ( value, i ) => ( value /= WHITE[ i ] ) > 216 / 24389 ? Math.cbrt( value ) : ( 24389 / 27 * value + 16 ) / 116 )

	return ( [ 116 * y - 16, 500 * ( x - y ), 200 * ( y - z ) ] )
}

function* combinations( list, count, from = 0 )
{
	var i
	var rest

	if ( count === 0 )
		yield []
	else
		for ( i = from; i <= list.length - count; i++ )
			for ( rest of combinations( list, count - 1, i + 1 ) )
				yield [ list[ i ], ...rest ]
}

// CIEDE2000
function difference( [ l1, a1, b1 ], [ l2, a2, b2 ] )
{
	var radian = Math.PI / 180
	var chroma = ( Math.hypot( a1, b1 ) + Math.hypot( a2, b2 ) ) / 2
	var g = 1.5 - .5 * Math.sqrt( chroma ** 7 / ( chroma ** 7 + 25 ** 7 ) )
	var c1 = Math.hypot( a1 * g, b1 )
	var c2 = Math.hypot( a2 * g, b2 )
	var h1 = ( Math.atan2( b1, a1 * g ) / radian + 360 ) % 360
	var h2 = ( Math.atan2( b2, a2 * g ) / radian + 360 ) % 360
	var turn = c1 * c2 === 0 ? 0 : ( ( h2 - h1 + 540 ) % 360 ) - 180
	var l = ( l1 + l2 ) / 2 - 50
	var c = ( c1 + c2 ) / 2
	var h = c1 * c2 === 0 ? h1 + h2 : ( h1 + turn / 2 + 360 ) % 360
	var t = 1 - .17 * Math.cos( ( h - 30 ) * radian ) + .24 * Math.cos( 2 * h * radian ) + .32 * Math.cos( ( 3 * h + 6 ) * radian ) - .2 * Math.cos( ( 4 * h - 63 ) * radian )
	var dl = ( l2 - l1 ) / ( 1 + .015 * l * l / Math.sqrt( 20 + l * l ) )
	var dc = ( c2 - c1 ) / ( 1 + .045 * c )
	var dh = 2 * Math.sqrt( c1 * c2 ) * Math.sin( turn * radian / 2 ) / ( 1 + .015 * c * t )
	var rotation = -2 * Math.sqrt( c ** 7 / ( c ** 7 + 25 ** 7 ) ) * Math.sin( 60 * radian * Math.exp( -( ( ( h - 275 ) / 25 ) ** 2 ) ) )

	return ( Math.sqrt( dl * dl + dc * dc + dh * dh + rotation * dc * dh ) )
}

//	color_blindness.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
