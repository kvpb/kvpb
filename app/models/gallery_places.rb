# The gallery's photographs and albums and the map's pins are objects, and this ties one to the other: it fetches the places the photographs were taken at (Karl, 2026-12-25: "The map automatically fetches locations from the gallery."). A photograph is where Karl's
# words say it is, or else where its camera kept that it was, at the town it was taken in and no closer, since the exact spot may be someone's home, which it then says itself, or else where its album is. The pin of a place goes where its outline tells
# (Outline). A place is looked for once, and Karl may move its pin afterwards, or describe it, and it is Karl's own from then on, whatever becomes of its photographs
class GalleryPlaces
  NEAR = 5_000 # meters: two places no farther apart whose names begin the same are one, "Pléneuf-Val-André, France" and "Pléneuf-Val-André, Bretagne, France"
  ALIKE = 0.1 # of two places of one name, how much less known one may be and still be the one that is meant

  def initialize( nominatim = Nominatim.new )
    @nominatim = nominatim
  end

  def fetch
    leave( Sighting.of_photos.includes( photo: :album ) )
    look_up( stray_photos )
    join_others
    clean_up
    name_photographs
    # an album is where its photographs say, and all of them do by now
    leave( Sighting.of_albums.includes( album: :photos ) )
    look_up( stray_albums )
    clean_up
  end

  private
    def words_of( work )
      work.is_a?( Album ) ? words_of_album( work ) : words_of_photo( work )
    end

    # what tells where a photograph is, the first that does being followed: its own words, unless they come from its position, or else that position, which has none, or else its album's words (Karl, 2026-12-25: "If it was found in EXIF data, it's used." and "Suppose I've entered location data from the back end for pictures in the gallery manually. The map is supposed to get it too.")
    def words_of_photo( photo )
      return [ photo.place ] if photo.place.present? && ( photo.place_overridden? || photo.latitude.nil? )
      words = []
      words << nil if photo.latitude && photo.longitude
      words << photo.album.location if photo.album.location.present?
      words
    end

    # one that has a single photograph is that photograph, for whoever looks at the gallery
    def words_of_album( album )
      album.photos.many? ? [ album.place ].compact : []
    end

    def clues( work )
      [ *( [ work.latitude, work.longitude ] if work.is_a?( Photo ) ), *words_of( work ) ]
    end

    # what has other words now is somewhere else
    def leave( sightings )
      sightings.reject { |sighting| words_of( sighting.photo || sighting.album ).include?( sighting.words ) }.each( &:delete )
    end

    # where the words are known already, or else where OpenStreetMap says
    def look_up( groups )
      asked, known = groups.partition { |words, _| Sighting.where( words: words ).none? }
      known.each { |words, works| sight( works, words, Sighting.find_by!( words: words ).place ) }
      settle( asked )
    end

    # the albums that are on no place yet, by the words for where they are
    def stray_albums
      Album.published.unscope( :order ).where.missing( :sighting ).preload( :photos ).order( :id ).group_by { |album| words_of( album ).first }.except( nil )
    end

    # the photographs that are on no place yet, by the words for where they are, those of the most first
    def stray_photos
      photos = Photo.joins( :album ).preload( :album ).merge( Album.published.unscope( :order ) ).where.missing( :sighting ).order( :id )
      told, untold = photos.reject { |photo| words_of( photo ).empty? }.partition { |photo| words_of( photo ).first }
      groups = told.group_by { |photo| words_of( photo ).first }
      untold.group_by { |photo| [ photo.latitude.round( 3 ), photo.longitude.round( 3 ) ] }.each do |position, group|
        answer = attempt { @nominatim.town( *position ) || [] }
        next if answer.nil?
        name, town = answer
        if name
          towns[ name ] = town
          located.concat( group )
        end
        # where there is no town, at sea, say, the album's words are left
        group.group_by { |photo| name || words_of( photo ).last }.except( nil ).each { |words, some| groups[ words ] = groups.fetch( words, [] ) + some }
      end
      groups.sort_by { |_, group| -group.length }
    end

    def towns
      @towns ||= {}
    end

    # the photographs whose position told their town
    def located
      @located ||= []
    end

    # those that can be one place only come first, each as soon as it is found, so that the map has it whatever happens to the next: of several of one name, the one that is meant is the closest to where Karl has been
    def settle( groups )
      doubtful = groups.filter_map do |words, works|
        name, found = attempt { look_for( words ) }
        next if name.nil?
        next [ works, words, name, found ] if found.many?
        put( works, words, name, found.first )
        nil
      end
      doubtful.each do |works, words, name, found|
        photos = works.flat_map { |work| work.is_a?( Album ) ? work.photos.to_a : [ work ] }
        known = photos.filter_map { |photo| [ photo.latitude.to_f, photo.longitude.to_f ] if photo.latitude && photo.longitude }.presence || Place.standing.located.map( &:whereabouts )
        put( works, words, name, found.min_by { |one| known.map { |position| Place.distance( position, one.position ) }.min || 0 } )
      end
    end

    # the words for a place, or for the one it is in when that one alone is known, and all the places they may mean
    def look_for( words )
      return [ words, [ towns[ words ] ] ] if towns[ words ]
      parts = words.split( /\s*,\s*/ )
      parts.each_index do |i|
        found = ways_to_ask( *parts.drop( i ) ).lazy.map { |name, asked| @nominatim.search( asked ).select { |one| one.called?( name ) } }.find( &:any? )
        next unless found
        found = found.select { |one| one.called_exactly?( parts[ i ] ) }.presence || found
        found = found.select { |one| found.map( &:weight ).max - one.weight <= ALIKE }
        # the index may have one place twice, as a town and as a district
        found = found.each_with_object( [] ) { |one, apart| apart << one if apart.none? { |other| Place.distance( other.position, one.position ) < NEAR } }
        return [ parts.drop( i ).join( ", " ), found ]
      end
      [ words, [] ]
    end

    # "stazione di Roma Termini, Roma, Italia", then without the words in between, which may be a region the index doesn't tell of, then the name alone ; and the same by its proper name, which begins at its first capital. What has none, "sky", isn't a place's
    def ways_to_ask( name, *around )
      proper = name[ /[\p{L}&&[^\p{Ll}]].*/m ]
      return [] if proper.nil?
      wider = around.empty? ? [ [] ] : ( 0...around.length ).map { |i| [ *around[ 0...around.length - 1 - i ], around.last ] } << []
      [ name, proper ].uniq.flat_map { |one| wider.map { |words| [ one, [ one, *words ].join( ", " ) ] } }
    end

    def put( works, words, name, found )
      position = attempt { @nominatim.aim( found ) } if found
      return if found && position.nil?
      place = position ? twin( name.split( "," ).first, position, Place.standing.located ) : Place.where( origin: "gallery", latitude: nil ).find_by( name: name )
      place ||= Place.create!( origin: "gallery", name: name, identifier: Place.identifier_for( name, Place.distinct.pluck( :identifier ).to_set ), latitude: position&.first, longitude: position&.last )
      sight( works, words, place )
    end

    # the one of these places that is the same, by its name and by where it is
    def twin( name, position, places )
      places.find { |place| Nominatim.words( place.label ) == Nominatim.words( name ) && Place.distance( place.whereabouts, position ) < NEAR }
    end

    # what tells where a photograph or an album is may have changed while it was looked for: it is left to the next time then, which that change has asked for
    def sight( works, words, place )
      works.each do |work|
        Sighting.transaction do
          now = work.class.find_by( id: work.id )
          Sighting.create!( ( work.is_a?( Album ) ? :album : :photo ) => now, place: place, words: ( words unless located.include?( work ) ) ) if now && clues( now ) == clues( work )
        end
      end
    end

    # what a file tells of too, or Karl's own hand, is told there, and has one pin. So has a town that positions alone tell of, when the gallery has words for it
    def join_others
      Place.where( origin: "gallery" ).located.find_each do |place|
        others = Place.standing.located.where.not( id: place.id )
        other = twin( place.label, place.whereabouts, others.where.not( origin: "gallery" ) )
        other ||= in_words( place, others.where( id: Sighting.where.not( words: nil ).select( :place_id ) ) ) if place.sightings.where.not( words: nil ).none?
        place.sightings.update_all( place_id: other.id ) if other
      end
    end

    # the one of these places a town is, by the gallery's own words, which may be fewer: Lamballe is part of Lamballe-Armor now
    def in_words( town, places )
      words = Nominatim.words( town.label )
      places.find { |place| Nominatim.words( place.label ).then { |its| its.any? && ( its - words ).empty? } && Place.distance( place.whereabouts, town.whereabouts ) < NEAR }
    end

    # a place nothing of the gallery is at any more is gone, and the others are dated by what is there
    def clean_up
      Place.where( origin: "gallery" ).find_each do |place|
        # next place.destroy! if place.sightings.none?   (Karl may have just described it)
        next Place.destroy_by( id: place.id, origin: "gallery" ) if place.sightings.none?
        days = Photo.where( id: place.sightings.published.select( :photo_id ) ).where.not( taken_at: nil ).pluck( :taken_at ).map( &:to_date )
        days += Album.where( id: place.sightings.published.select( :album_id ) ).pluck( :taken_from, :taken_until ).flatten.compact
        place.update!( starts_on: days.min, ends_on: days.max )
      end
    end

    # a photograph that its file alone tells of says where it is itself, as its place is called, which is in Karl's words where another photograph has them (Karl, 2026-12-25: "If it was found in EXIF data, it's used."). One whose place has become Karl's own goes on saying what it said
    def name_photographs
      Sighting.of_photos.where( words: nil ).includes( :photo, :place ).each do |sighting|
        photo, place = sighting.photo, sighting.place
        name = place.name if place.origin == "gallery"
        # name ||= place.sightings.where.not( words: nil ).pick( :words ) || photo.place.presence || place.name
        words = place.sightings.where.not( words: nil ).order( :id ).pluck( :words )
        name ||= ( [ place.name, *words ] & [ photo.place ] ).first || words.first || photo.place.presence || place.name
        # the map knows already
        photo.update_columns( place: name, updated_at: Time.current ) unless photo.place_overridden? || photo.place == name
      end
    end

    # what can't be asked now will be the next time
    def attempt
      yield
    rescue Nominatim::Silent => error
      Rails.logger.warn( "The map couldn't ask where a place is: #{ error.message }" )
      nil
    end
end

#	gallery_places.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
