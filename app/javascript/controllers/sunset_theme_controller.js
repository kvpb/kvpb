import { Controller } from "@hotwired/stimulus"

// Forces dark or light theme based on real sunrise/sunset at the visitor's location,
// overriding prefers-color-scheme (which stays as the fallback, handled purely in CSS,
// when geolocation is denied or unavailable). Re-checks periodically so a tab left open
// across sunset still switches without a reload.
// (Since 2026-12-23 the fallback is the visitor's clock, by daylight.js, and prefers-color-scheme only that of a browser which runs no script. Karl: "When the web app can't locate the user with their location, it should
// resort to do it via the clock.")

// the place the visitor's browser has given, kept from one page to the next, so that a page opened from another doesn't go by the clock again until it is given anew
let placeGiven = null

export default class extends Controller {
  static values = { recheckDelay: { type: Number, default: 300000 } }
  // ignoreSwitch: the fake error page's, which takes the time of day's appearance as the web app was first coloured, with no light switch (Karl, 2026-12-22)
  // (until 2026-12-23: such a page takes the appearance the web app had just before it, the light switch's too. Karl: "au dernier state avant elles")
  // static values = { recheckDelay: { type: Number, default: 300000 }, ignoreSwitch: { type: Boolean, default: false } }

  connect() {
    // if ( localStorage.getItem( "theme_override" ) ) return
    // if ( !this.ignoreSwitchValue && localStorage.getItem( "theme_override" ) ) return
    if ( this.switched ) return
    this.startWatching( placeGiven || window.daylight.placeByClock() )
    if ( !navigator.geolocation ) return
    navigator.geolocation.getCurrentPosition(
      // ( position ) => this.startWatching( position.coords.latitude, position.coords.longitude ),
      ( position ) => {
        placeGiven = { latitude: position.coords.latitude, longitude: position.coords.longitude }
        if ( this.element.isConnected ) this.startWatching( placeGiven )
      },
      () => {},
      { maximumAge: 3600000, timeout: 10000 }
    )
  }

  disconnect() {
    clearInterval( this.interval )
  }

  // the light switch has the last word on every page, the fake error page, which doesn't display it, too
  get switched() {
    // return !this.ignoreSwitchValue && window.daylight.switched()
    return window.daylight.switched()
  }

  // startWatching( latitude, longitude ) {
  //   this.applyTheme( latitude, longitude )
  //   this.interval = setInterval( () => this.applyTheme( latitude, longitude ), this.recheckDelayValue )
  // }

  // applyTheme( latitude, longitude ) {
  //   const now = new Date()
  //   const { sunrise, sunset } = sunTimes( latitude, longitude, now )
  //   if ( Number.isNaN( sunrise ) || Number.isNaN( sunset ) ) return

  //   const nowMinutes = now.getUTCHours() * 60 + now.getUTCMinutes()
  //   const theme = ( nowMinutes < sunrise || nowMinutes >= sunset ) ? "dark" : "light"
  //   document.documentElement.dataset.theme = theme
  //   document.documentElement.style.colorScheme = theme
  // }

  startWatching( place ) {
    clearInterval( this.interval )
    this.applyTheme( place )
    this.interval = setInterval( () => this.applyTheme( place ), this.recheckDelayValue )
  }

  applyTheme( place ) {
    // a switch flipped on a page left open was flipped back by the sun within five minutes
    if ( this.switched ) return clearInterval( this.interval )
    const theme = window.daylight.appearance( place )
    window.daylight.show( theme )
    document.getElementById( "theme_toggle" )?.setAttribute( "aria-checked", theme === "dark" )
  }
}

// (the sun's formulas, sunTimes, are in daylight.js, which reads them before the page is drawn)

//	sunset_theme_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
