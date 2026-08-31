# The map of the years at the head of the gallery: a square for every year something was photographed in, each shown by the
# photograph of that page Karl chose for it or, where he hasn't, the one visitors have looked at longest, and between the years
# whichever trips and events Karl has chosen to list by hand, each placed among them by its own date, newest first. Built from the
# albums the visitor may see — a guest's published ones, the admin's all of them — so a page never appears on it that has nothing
# to open
#
# The featured works are page zero, where the gallery opens: photographs, each shown there by itself whatever album it is in. Their square — first of all, whatever its date, with no lettering — is
# on the map only when there are featured works and Karl has switched it on in the settings, which it isn't until he does: page zero
# needs no square of its own, the gallery's address leads to it
#
# A featured work is shown on page zero as well as in its album, on the page of that album's year — page zero is one more way to it, not the place it was
# moved to — so a year all of whose photographs are featured has its square like any other
#
# An album belongs to the year of its most recent photograph: the same date the gallery already sorts by. Albums with no
# date at all are not lost, they are the last square, "sometime"
class YearMap
  FEATURED = :featured
  # the page of the albums with no date: "sometime" is what it is titled, and this is what its address says (Karl, 2026-12-25: "The URL for date-less photos should end in '?year=OUTATIME'."), an easter egg: the licence plate of the DeLorean in Back to the Future
  # SOMETIME = :sometime
  SOMETIME = :OUTATIME

  Entry = Struct.new( :year, :album, :photo, keyword_init: true ) do
    # A square for a whole page — the featured works, a year or the albums with no date — rather than for one album listed by hand
    def year_tile?
      album.nil?
    end

    # What a listed square is called: its own title if it was given one, else the album's, else nothing — and the date
    # it carries underneath is then all there is to call it by
    def title
      return nil if year_tile?
      album.map_title.presence || album.title.presence
    end

    def date_label
      album&.captured_period_label
    end

    # Placed by date, a year's own square before whatever was listed by hand within that year, those with no date last of all.
    # Ascending, so the map reads it from the end
    def sort_key
      [ year.is_a?( Integer ) ? year : 0, year_tile? ? 1 : 0, album&.taken_until&.jd.to_i, album&.id.to_i ]
    end
  end

  # featured_tile: whether the featured works have a square of their own on the map — Karl's choice, off until he makes it
  def initialize( albums, featured_tile: false )
    @albums = albums.reorder( taken_until: :desc, id: :desc )
    @featured_tile = featured_tile
  end

  # Whether any photograph is a featured work, which is what gives the gallery a page zero
  def featured?
    photo_rows.any? { |row| row[ 4 ] }
  end

  # Every year something was photographed in, a featured work included, newest first, those with no date — if there are any — after the
  # oldest of them
  def years
    @years ||= begin
      dated = rows.filter_map { |_, taken_until| taken_until&.year }.uniq
      rows.any? { |_, taken_until| taken_until.nil? } ? dated + [ SOMETIME ] : dated
    end
  end

  # Every page of the gallery, in the order Older and Newer walk them: page zero first, when there is one, then the years
  def pages
    @pages ||= ( featured? ? [ FEATURED ] : [] ) + years
  end

  # The featured works' square, if there is to be one, always comes first, whatever its date; the years and whatever was listed by hand
  # follow it, newest first
  def entries
    @entries ||= featured_entries + ( year_entries + listed_entries ).sort_by( &:sort_key ).reverse
  end

  private
    # Each album's id and the date it is sorted by, in the order the gallery shows them
    def rows
      @rows ||= @albums.pluck( :id, :taken_until )
    end

    # Each photograph's id, album, running total of seconds visitors have spent on it, place in its album and whether it is a featured work
    def photo_rows
      @photo_rows ||= Photo.where( album_id: @albums.unscope( :order ).select( :id ) ).pluck( :id, :album_id, :dwell_seconds, :position, :featured )
    end

    # Every page a photograph is shown on, as the map names it: that of its album's year, and page zero as well if it is a featured work
    def pages_of( album_id, featured )
      year = years_of_albums[ album_id ]
      featured ? [ year, FEATURED ] : [ year ]
    end

    def years_of_albums
      @years_of_albums ||= rows.to_h { |id, taken_until| [ id, taken_until&.year || SOMETIME ] }
    end

    # The most famous picture of each page is the one visitors have looked at longest. Until there are any figures to go
    # by — or between two with the same — it is whichever the page itself would show first
    def best_photo_ids
      @best_photo_ids ||= begin
        rank = rows.each_with_index.to_h { |( id, _ ), index| [ id, index ] }
        photo_rows.flat_map { |row| pages_of( row[ 1 ], row[ 4 ] ).map { |page| [ page, row ] } }.group_by( &:first ).transform_values do |group|
          group.map( &:last ).min_by { |_, album_id, dwell, position, _| [ -dwell, rank[ album_id ], position ] }.first
        end
      end
    end

    # But a page's picture can be chosen by hand, and then that is the one — for as long as it still is one of that page's own
    # photographs a visitor may see: one moved to another year, no longer a featured work's or left unpublished no longer counts, and
    # the page goes back to the one visitors have looked at longest
    def chosen_photo_ids
      @chosen_photo_ids ||= begin
        pages_of_photo = photo_rows.to_h { |id, album_id, _, _, featured| [ id, pages_of( album_id, featured ) ] }
        YearCover.photo_ids.select { |page, photo_id| pages_of_photo[ photo_id ]&.include?( page ) }
      end
    end

    # The same for one album: the one it has been looked at longest by, else its first
    def best_photo_id_of( album_id )
      group = photo_rows.select { |_, id| id == album_id }
      group.min_by { |_, _, dwell, position| [ -dwell, position ] }&.first
    end

    def featured_entries
      return [] unless featured_tile?
      [ Entry.new( year: FEATURED, photo: photos[ chosen_photo_ids[ FEATURED ] || best_photo_ids[ FEATURED ] ] ) ]
    end

    # Whether the featured works have their square on the map: when Karl has asked for it, and only if there are any to show
    def featured_tile?
      @featured_tile && featured?
    end

    # The pages that have a square on the map: every year, and the featured works as well when theirs is shown
    def tile_pages
      ( featured_tile? ? [ FEATURED ] : [] ) + years
    end

    def year_entries
      years.map { |year| Entry.new( year: year, photo: photos[ chosen_photo_ids[ year ] || best_photo_ids[ year ] ] ) }
    end

    # Whichever albums Karl listed by hand: shown by the photograph he picked for each, or the album's own best
    def listed_entries
      @albums.listed_on_map.map do |album|
        Entry.new( year: album.taken_until&.year || SOMETIME, album: album, photo: photos[ album.map_photo_id || best_photo_id_of( album.id ) ] )
      end
    end

    # Only the photographs a square will actually show, all at once, with their pictures
    def photos
      @photos ||= Photo.with_attached_image.where( id: shown_ids ).index_by( &:id )
    end

    def shown_ids
      tile_pages.map { |page| chosen_photo_ids[ page ] || best_photo_ids[ page ] } + @albums.listed_on_map.map { |album| album.map_photo_id || best_photo_id_of( album.id ) }
    end
end

#	year_map.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
