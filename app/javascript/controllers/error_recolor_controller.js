import { Controller } from "@hotwired/stimulus"

// A fake error page, once its two lines have become 'I am Error.', takes the colours of an ordinary page (Karl, 2026-12-22). The stylesheet times it: the closing glow starting to clear, the animation whose start is heard
// here, is the moment the change is finished; the two classes are the stylesheet's, the first for the second the change takes, the second for good
// Since 2026-12-25 it is timed as the colours that come back to the logo at the end of Metal Gear Solid 4: Guns Of The Patriots, over two seconds, and an animation of the stylesheet's, error_recolor_cue, starts for that alone
export default class extends Controller {
  // static values = { duration: { type: Number, default: 1000 } }
  static values = { duration: { type: Number, default: 2000 } }

  connect() {
    this.element.classList.remove( "error_recolored", "error_recoloring" )
  }

  disconnect() {
    clearTimeout( this.timeout )
  }

  transformed( event ) {
    // if ( event.animationName !== "error_flare_out" ) return
    if ( event.animationName !== "error_recolor_cue" ) return
    this.element.classList.add( "error_recoloring", "error_recolored" )
    this.timeout = setTimeout( () => this.element.classList.remove( "error_recoloring" ), this.durationValue + 100 )
  }
}

//	error_recolor_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
