import { Controller } from "@hotwired/stimulus"

// A manual light/dark switch. Flipping it stores the choice, and from then on it overrides
// the sunset controller's automatic schedule permanently, the same way flipping a real light
// switch overrides whatever a timer was doing.
// (For the session only since 2026-12-23, no longer permanently. Karl: "since the web app makes the browser store no cookie, lighting or dimming the website via the light switch only sets it to remain lit or dimmed for the
// current session only, as the web app can automatically more or less localize the user.")
export default class extends Controller {
  connect() {
    // const stored = localStorage.getItem( "theme_override" )
    const stored = window.daylight.switched()
    const theme = stored || document.documentElement.dataset.theme || ( matchMedia( "(prefers-color-scheme: dark)" ).matches ? "dark" : "light" )
    document.documentElement.dataset.theme = theme
    document.documentElement.style.colorScheme = theme
    this.element.setAttribute( "aria-checked", theme === "dark" )
  }

  toggle() {
    const theme = document.documentElement.dataset.theme === "dark" ? "light" : "dark"
    document.documentElement.dataset.theme = theme
    document.documentElement.style.colorScheme = theme
    // localStorage.setItem( "theme_override", theme )
    sessionStorage.setItem( "theme_override", theme )
    this.element.setAttribute( "aria-checked", theme === "dark" )
    // the pages the browser holds for its arrows hear of it, and are loaded again when one brings them back (daylight.js says why)
    window.daylight.line?.postMessage( theme )
  }
}

//	theme_toggle_controller.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
