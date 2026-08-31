class AlbumsController < ApplicationController
  before_action :set_album, only: %i[show edit update destroy]
  before_action :require_admin, except: %i[index show]
  before_action :require_visible_album, only: :show
  before_action :redirect_if_section_empty, only: :index
  before_action :redirect_from_former_address, only: :index

  # Page zero, when there is one, is Karl's featured works — photographs, each shown by itself whatever album it is in — with no title: it is where the gallery opens. After it comes a page for
  # each year, the newest first, and the one of the albums with no date last of all. The page shown when none is asked for is the first there is: while
  # nothing is featured there is no page zero, and the gallery opens on its newest year. Older and Newer lead to the page before and
  # the page after the one shown, never to one with nothing in it. A featured work is shown on page zero as well as on the page of
  # its year, and in its album. The map has a square for page zero only if Karl has switched it on in the settings
  def index
    @map = YearMap.new( visible_albums, featured_tile: Setting.current.featured_works_visible? )
    @pages = @map.pages
    @page = requested_page
    @albums = albums_of( @page )
    @featured_photos = featured_photos_of( @page )
    position = @pages.index( @page )
    @newer_page = @pages[ position - 1 ] if position&.positive?
    @older_page = @pages[ position + 1 ] if position
    @year_cover = YearCover.of( @page ) if admin? && @page
  end

  def show
    return unless admin?
    @page = @album.taken_until&.year || YearMap::SOMETIME
    @year_cover = YearCover.of( @page )
    @featured_cover = YearCover.of( YearMap::FEATURED )
  end

  def new
    @album = Album.new
  end

  def create
    @album = Album.new( album_params.except( :photos ) )
    if @album.save
      attach_photos( album_params[ :photos ] )
      @album.refresh_captured_period!
      redirect_to album_path( @album ), notice: "Album created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @album.update( album_params.except( :photos ) )
      attach_photos( album_params[ :photos ] )
      @album.refresh_captured_period!
      redirect_to album_path( @album ), notice: "Album updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @album.destroy
    redirect_to see_path, notice: "Album deleted."
  end

  private
    def set_album
      @album = Album.find_by!( identifier: params[ :identifier ] )
    end

    def require_visible_album
      raise ActiveRecord::RecordNotFound if !@album.published? && !admin?
    end

    def visible_albums
      admin? ? Album.all : Album.published
    end

    # The page of the albums with no date is asked for as OUTATIME (Karl, 2026-12-25: "The URL for date-less photos should end in '?year=OUTATIME'."), and by no other name: a link kept from before then, and
    # one typed in lower case, are led to it
    def redirect_from_former_address
      # redirect_to see_path( year: YearMap::SOMETIME ), status: :moved_permanently if params[ :year ] == "undated"
      asked = params[ :year ].to_s
      return if asked == YearMap::SOMETIME.to_s

      redirect_to see_path( year: YearMap::SOMETIME ), status: :moved_permanently if %w[ outatime sometime undated ].include?( asked.downcase )
    end

    # The year — or OUTATIME — asked for in the address, else the first page there is. A page with nothing in it, a year
    # nothing was taken in, is no page at all; and page zero has no address of its own to ask for, it is the gallery's
    def requested_page
      year = params[ :year ].to_s
      return @pages.first if year.blank?
      page = year == YearMap::SOMETIME.to_s ? YearMap::SOMETIME : year.to_i
      raise ActiveRecord::RecordNotFound unless @map.years.include?( page )
      page
    end

    # The albums a year's page, or the one of those with no date, is made of; page zero is made of photographs, not albums
    def albums_of( page )
      return Album.none if page.nil? || page == YearMap::FEATURED
      pool = page == YearMap::SOMETIME ? visible_albums.with_no_date : visible_albums.in_year( page )
      pool.reorder( taken_until: :desc, id: :desc ).includes( photos: { image_attachment: :blob } )
    end

    # Page zero: the photographs Karl marked as featured works, each by itself whatever album it is in, the most recent first — by its own date, or its album's where it has none —
    # and, within one day, as the albums go: the later album first, a photograph before the next of its album
    def featured_photos_of( page )
      return [] unless page == YearMap::FEATURED
      Photo.featured.where( album_id: visible_albums.unscope( :order ).select( :id ) ).includes( { image_attachment: :blob }, { album: :photos } ).sort_by do |photo|
        date = photo.taken_at&.to_date || photo.album.taken_until
        [ date ? -date.jd : Float::INFINITY, -photo.album_id, photo.position ]
      end
    end

    def redirect_if_section_empty
      redirect_to root_path if helpers.section_empty?( :gallery ) && !admin?
    end

    def album_params
      params.require( :album ).permit( :title, :location, :description, :identifier, :published_at, :cover_photo, :map_listed, :map_title, :map_photo_id, photos: [] )
    end

    # Each newly uploaded file becomes its own Photo, positioned after whatever's already in the
    # album, immediately read for whatever EXIF it carries — nothing here is a bare attachment
    # anymore, so every photo has somewhere of its own to hold a manual override later
    def attach_photos( files )
      return if files.blank?
      next_position = @album.photos.maximum( :position ).to_i
      files.each do |file|
        next unless file.respond_to?( :original_filename )
        next_position += 1
        photo = @album.photos.create!( position: next_position )
        photo.image.attach( file )
        photo.refresh_from_exif!
      end
    end
end

#	albums_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
