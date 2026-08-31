import { Controller } from "@hotwired/stimulus"

// Characters falling behind the page as in The Matrix, but in black and white, as a monochrome terminal would have shown them: every one of them stays in its cell, and it is the head of each fall that goes down, a cell at a time, writing as it goes, what it wrote fading behind it
const GLYPHS = {
	katakana: "ｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉﾊﾋﾌﾍﾎﾏﾐﾑﾒﾓﾔﾕﾖﾗﾘﾙﾚﾛﾜﾝ0123456789:.=*+-<>",
	code: "abcdefghijklmnopqrstuvwxyz0123456789{}[]()<>;:.,=+-*/&|!?#$%^~_\\\"'"
}
const SIZE = 14 // a cell's height; it is .6 of it wide
const PACE = 1000 / 15 // from one state of the screen to the next, in milliseconds
const LEVELS = 12 // of grey, as many as a terminal's phosphor is seen to go through

export default class extends Controller {
	static values = { glyphs: String }

	connect()
	{
		this.pen = this.element.getContext( "2d" )
		this.still = matchMedia( "( prefers-reduced-motion: reduce )" )
		this.resize = this.resize.bind( this )
		this.step = this.step.bind( this )
		this.colored = new MutationObserver( () => this.draw() ) // day or night
		this.colored.observe( document.documentElement, { attributes: true, attributeFilter: [ "data-theme" ] } )
		window.addEventListener( "resize", this.resize )
		this.still.addEventListener( "change", this.resize )
		this.resize()
	}

	disconnect()
	{
		cancelAnimationFrame( this.frame )
		this.colored.disconnect()
		window.removeEventListener( "resize", this.resize )
		this.still.removeEventListener( "change", this.resize )
	}

	resize()
	{
		var density = Math.min( window.devicePixelRatio, 2 )
		var columns = Math.ceil( window.innerWidth / ( SIZE * .6 ) )
		var rows = Math.ceil( window.innerHeight / SIZE )
		var i

		cancelAnimationFrame( this.frame )
		if ( columns !== this.columns || rows !== this.rows )
		{
			this.columns = columns
			this.rows = rows
			this.cells = Array.from( { length: columns * rows }, () => ( { glyph: " ", age: LEVELS } ) )
			this.falls = Array.from( { length: columns }, () => this.fall( true ) )
			for ( i = 0; i < rows; i++ ) // it has been raining for a while when the page opens
				this.advance()
		}
		this.element.width = window.innerWidth * density
		this.element.height = window.innerHeight * density
		this.pen.setTransform( density, 0, 0, density, 0, 0 )
		this.draw()
		this.last = performance.now()
		if ( !this.still.matches )
			this.frame = requestAnimationFrame( this.step )
	}

	// where a column's next fall starts, above the window, how many states it stays in a cell, and how long what it writes takes to fade
	fall( first )
	{
		return ( { row: -Math.floor( Math.random() * this.rows * ( first ? 2 : 1 ) ), wait: 1 + Math.floor( Math.random() * 3 ), waited: 0, fade: 1 + Math.floor( Math.random() * 3 ) } )
	}

	step( now )
	{
		this.frame = requestAnimationFrame( this.step )
		if ( now - this.last < PACE )
			return
		this.last = now
		this.advance()
		this.draw()
	}

	advance()
	{
		var fall
		var cell
		var column
		var row

		this.turn = ( this.turn || 0 ) + 1
		for ( column = 0; column < this.columns; column++ )
		{
			fall = this.falls[ column ]
			for ( row = 0; row < this.rows; row++ )
			{
				cell = this.cells[ column + row * this.columns ]
				if ( cell.age < LEVELS && this.turn % fall.fade === 0 )
					cell.age++
				if ( cell.age < LEVELS && Math.random() < .01 ) // now and then one changes where it is
					cell.glyph = this.glyph()
			}
			if ( ++fall.waited < fall.wait )
				continue
			fall.waited = 0
			fall.row++
			if ( 0 <= fall.row && fall.row < this.rows )
				this.cells[ column + fall.row * this.columns ] = { glyph: this.glyph(), age: 0 }
			else if ( this.rows <= fall.row )
				this.falls[ column ] = this.fall()
		}
	}

	draw()
	{
		var width = SIZE * .6
		var level
		var cell
		var i

		this.pen.clearRect( 0, 0, window.innerWidth, window.innerHeight )
		this.pen.fillStyle = getComputedStyle( document.documentElement ).getPropertyValue( "--color-fg" )
		this.pen.font = `${ SIZE - 2 }px "Arial Mono MT Pro", "Courier New", "Hiragino Kaku Gothic Pro", monospace`
		this.pen.textBaseline = "top"
		for ( level = 0; level < LEVELS; level++ )
		{
			this.pen.globalAlpha = level === 0 ? 1 : .75 * ( 1 - level / LEVELS )
			for ( i = 0; i < this.cells.length; i++ )
			{
				cell = this.cells[ i ]
				if ( cell.age === level )
					this.pen.fillText( cell.glyph, ( i % this.columns ) * width, Math.floor( i / this.columns ) * SIZE )
			}
		}
	}

	glyph()
	{
		var glyphs = GLYPHS[ this.glyphsValue ]

		return ( glyphs[ Math.floor( Math.random() * glyphs.length ) ] )
	}
}

//	rain_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
