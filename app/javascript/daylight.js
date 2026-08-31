// Day or night by the sun, told before the page is first drawn. The web app goes by the sunrise and the sunset of the place the visitor is in and, while their browser hasn't said which that is, or where it never does, by
// their clock (Karl, 2026-12-23: "When the web app can't locate the user with their location, it should resort to do it via the clock."). This is a plain script, read in the head, and not a module: a module runs once the whole
// page has been read, by when it has been drawn, in the appearance of the visitor's system, and the right one would then come in before their eyes. sunset_theme_controller.js goes on from here, with the hours that pass and the place, once it is known
window.daylight = {
	// "light" while the sun is up in a place, "dark" while it is down
	appearance( { latitude, longitude }, date = new Date() ) {
		const { sunrise, sunset } = this.sunTimes( latitude, longitude, date )
		// a day is a circle: what counts is how far the time is from midday, whichever side of midnight UTC the two are on, the sun rising on the other side of it in Japan and setting on the other side of it in America
		const fromMidday = ( ( date.getUTCHours() * 60 + date.getUTCMinutes() - ( sunrise + sunset ) / 2 ) % 1440 + 2160 ) % 1440 - 720
		return Math.abs( fromMidday ) < ( sunset - sunrise ) / 2 ? "light" : "dark"
	},

	// The place a clock is likely to be in. Its longitude is that of its time zone, a degree for every four minutes ahead of UTC, less the half an hour most countries set theirs ahead of their sun, and its latitude goes by its
	// summer time: the north has it in July, the south in January, and a country without any is taken to be on the equator. In Paris the sunrise and the sunset are then right to half an hour, all year round
	placeByClock( date = new Date() ) {
		const [ january, july ] = [ 0, 6 ].map( ( month ) => -new Date( date.getFullYear(), month, 1 ).getTimezoneOffset() )
		return { latitude: july > january ? 47 : ( january > july ? -35 : 0 ), longitude: Math.min( january, july ) / 4 - 7.5 }
	},

	// What the light switch was last set to in this session, if it was used in it, which has the last word until the session ends (Karl, 2026-12-23: "lighting or dimming the website via the light switch only sets it to remain
	// lit or dimmed for the current session only, as the web app can automatically more or less localize the user")
	switched() {
		try {
			return sessionStorage.getItem( "theme_override" )
		} catch ( error ) {
			return null
		}
	},

	show( theme ) {
		document.documentElement.dataset.theme = theme
		document.documentElement.style.colorScheme = theme
	},

	// NOAA solar position formulas. Returns { sunrise, sunset } as minutes past UTC midnight
	// for the given latitude/longitude (standard sign convention: north/east positive) and date.
	// (sunset_theme_controller.js's, moved here as they were)
	sunTimes( latitude, longitude, date ) {
		const RAD = Math.PI / 180
		const startOfYear = new Date( Date.UTC( date.getUTCFullYear(), 0, 1 ) )
		const dayOfYear = Math.floor( ( date - startOfYear ) / 86400000 ) + 1
		const fractionalYear = ( 2 * Math.PI / 365 ) * ( dayOfYear - 1 + ( date.getUTCHours() - 12 ) / 24 )

		const equationOfTime = 229.18 * (
			0.000075
			+ 0.001868 * Math.cos( fractionalYear )
			- 0.032077 * Math.sin( fractionalYear )
			- 0.014615 * Math.cos( 2 * fractionalYear )
			- 0.040849 * Math.sin( 2 * fractionalYear )
		)

		const declination = 0.006918
			- 0.399912 * Math.cos( fractionalYear )
			+ 0.070257 * Math.sin( fractionalYear )
			- 0.006758 * Math.cos( 2 * fractionalYear )
			+ 0.000907 * Math.sin( 2 * fractionalYear )
			- 0.002697 * Math.cos( 3 * fractionalYear )
			+ 0.00148 * Math.sin( 3 * fractionalYear )

		const zenith = 90.833 * RAD // 90° + atmospheric refraction + solar radius
		const latitudeRad = latitude * RAD
		// const hourAngleDegrees = Math.acos(
		//	( Math.cos( zenith ) / ( Math.cos( latitudeRad ) * Math.cos( declination ) ) )
		//	- Math.tan( latitudeRad ) * Math.tan( declination )
		// ) / RAD // NaN past the polar circles when the sun doesn't rise/set that day
		// past the polar circles, on a day the sun doesn't rise, the angle is 0, and all of it is night, and on one it doesn't set, 180, and all of it is day
		const hourAngleDegrees = Math.acos( Math.max( -1, Math.min( 1,
			( Math.cos( zenith ) / ( Math.cos( latitudeRad ) * Math.cos( declination ) ) )
			- Math.tan( latitudeRad ) * Math.tan( declination )
		) ) ) / RAD

		const solarNoon = 720 - 4 * longitude - equationOfTime
		return {
			sunrise: solarNoon - 4 * hourAngleDegrees,
			sunset: solarNoon + 4 * hourAngleDegrees
		}
	}
}

window.daylight.show( window.daylight.switched() || window.daylight.appearance( window.daylight.placeByClock() ) )

// what the light switch left in a browser for good, until that day, is taken away
try {
	localStorage.removeItem( "theme_override" )
} catch ( error ) {}

// A browser may hold a page that was left, and its arrows then put it back as it was, in the appearance it had, though the light switch has been flipped on another page since; Firefox even goes on telling it what the switch
// was set to before. Every page therefore keeps a line open to the switch: a browser lets go of a page it holds as soon as that page is spoken to, and an arrow then loads it again, lit or dimmed as the switch says (Karl,
// 2026-12-23: "si on a forcibly set l'appearance du website, elle est censée rester à la restauration de la couleur de l'easter egg"). While nobody touches the switch, the arrows bring pages back at once, as they did
try {
	window.daylight.line = new BroadcastChannel( "light switch" )
} catch ( error ) {}

//	daylight.js
//	kvpb.fr
//
//	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
//	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
//	local-part@domain
//
//	Copyright 2026 by Karl Vincent Pierre Bertin
//
//	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
