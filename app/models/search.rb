# What the find overlay looks for: the webpages of the site, one result each. The sections that are on show, under the
# words a visitor would use for them, and the pages inside them, an article, an album, a print, found by what they
# contain, an album by its photos and its written passages as well as by its own title; and the about me page, found by
# the skills and milestones it lists. Each result carries just enough to be drawn as a card and to link to the page.
# Matching is a plain substring, case-insensitive on ASCII, so a query needs no syntax. What isn't published isn't
# found, and the Hall of Fame, which is linked from nowhere, is never looked in
class Search
  MINIMUM_LENGTH = 2
  LIMIT_PER_KIND = 6

  Result = Struct.new( :kind, :title, :detail, :path, :image, keyword_init: true )

  # what a visitor might type to mean each section, besides its own name
  SECTION_WORDS = {
    read: [ "read", "journal", "article", "articles", "news", "newspaper", "front page", "blog", "writing", "text" ],
    see: [ "see", "gallery", "photo", "photos", "photograph", "photographs", "photography", "album", "albums", "picture", "pictures", "image", "images", "print", "prints" ],
    code: [ "code", "repository", "repositories", "git", "github", "source", "program", "programs", "script", "scripts", "software" ],
    map: [ "map", "place", "places", "points of interest", "travel", "travels", "trip", "trips", "visit", "visits", "exploration", "explorations", "discovery", "discoveries" ],
    about: [ "about", "about me", "get to know", "contact", "contact me", "message", "timeline", "skills", "cv", "resume", "who" ]
  }.freeze

  attr_reader :query

  def initialize( query )
    @query = query.to_s.strip
  end

  def results
    return [] if query.length < MINIMUM_LENGTH

    sections + about + articles + albums + prints + repositories + places
  end

  private
    def routes
      Rails.application.routes.url_helpers
    end

    def pattern
      @pattern ||= "%#{ ActiveRecord::Base.sanitize_sql_like( query ) }%"
    end

    def matching( scope, *columns )
      condition = columns.map { |column| "#{ scope.table_name }.#{ column } LIKE :pattern ESCAPE '\\'" }.join( " OR " )
      scope.where( condition, pattern: pattern ).limit( LIMIT_PER_KIND )
    end

    # as the database's LIKE matches: what was asked for anywhere in a field, whatever its case, % and _ standing for themselves
    def written( entries, *fields )
      entries.select { |entry| fields.any? { |field| entry.public_send( field ).to_s.downcase.include?( query.downcase ) } }.first( LIMIT_PER_KIND )
    end

    def excerpt( text )
      text.to_s.squish.truncate( 110, separator: " " )
    end

    # def image_path( attachment )
    #   routes.rails_blob_path( attachment, only_path: true ) if attachment&.attached?
    # end
    # a gallery's cover is a rendition as often as an attachment, and a rendition has no attached?: both get the address an <img> would be given for them
    def image_path( image )
      return if image.nil? || ( image.respond_to?( :attached? ) && !image.attached? )

      routes.polymorphic_path( image, only_path: true )
    end

    def count( number, noun )
      "#{ number } #{ noun.pluralize( number ) }"
    end

    def word_matches?( key )
      SECTION_WORDS.fetch( key ).any? { |word| word.include?( query.downcase ) }
    end

    # the sections that are on show, previewed: what is in them, and the latest picture from them when there is one
    def sections
      found = []

      if word_matches?( :read ) && Article.published.exists?
        latest = Article.published.first
        # found << Result.new( kind: "section", title: "journal", detail: "#{ count( Article.published.count, "article" ) } · latest: #{ excerpt( latest.headline ) }", path: routes.read_path, image: image_path( latest.cover_image ) )
        edition = latest.edition_for( Current.language )
        found << Result.new( kind: "section", title: "journal", detail: [ count( Article.published.count, "article" ), ( "latest: #{ excerpt( edition.headline ) }" if edition&.headline.present? ) ].compact.join( " · " ), path: routes.read_path, image: edition&.thumbnail&.[]( "src" ) )
      end

      if word_matches?( :see ) && Album.published.exists?
        latest = Album.published.first
        summary = [ count( Album.published.count, "album" ), count( Photo.where( album: Album.published ).count, "photo" ), count( Print.published.count, "print" ) ].join( " · " )
        found << Result.new( kind: "section", title: "gallery", detail: summary, path: routes.see_path, image: image_path( latest.cover ) )
      end

      if word_matches?( :code ) && all_repositories.any?
        found << Result.new( kind: "section", title: "code", detail: "#{ count( all_repositories.size, "repository" ) } · latest: #{ all_repositories.first.name }", path: routes.code_path )
      end

      if word_matches?( :map ) && Place.published.exists?
        found << Result.new( kind: "section", title: "map", detail: "#{ count( Place.published.count, "place" ) } · latest: #{ Place.published.latest_first.first.name }", path: routes.map_path )
      end

      found
    end

    # one page for everything on it: named as a section, or found by a skill or a milestone it lists, in which case
    # the card says which
    def about
      # matched = matching( Skill.where( category: Skill::DISPLAYED_CATEGORIES ).ordered, :name ).pluck( :name ) +
      #   matching( Milestone.visible.chronological, :title, :organization, :location, :description, :date_label ).pluck( :title )
      # the timeline and the lists are written in the code (Resume), so that is where they are looked through
      matched = written( Resume.skills_by_category.values.flatten, :name ).map( &:name ) +
        written( Resume.milestones, :title, :organization, :location, :description, :date_label ).map( &:title )
      return [] unless word_matches?( :about ) || matched.any?

      detail = word_matches?( :about ) || matched.empty? ? "who I am, told as a timeline, and a way to reach me" : excerpt( matched.first( 2 ).join( " · " ) )
      [ Result.new( kind: "section", title: "get to know & contact", detail: detail, path: routes.root_path ) ]
    end

    # def articles
    #   matching( Article.published, :headline, :subheadline, :kicker, :lede, :body ).map do |article|
    #     Result.new( kind: "article", title: article.headline, detail: excerpt( article.subheadline.presence || article.lede ), path: routes.article_path( article ) )
    #   end
    # end
    # an article is found by the words of any of its files, whatever its language, and shown once, by the title of the one found; the body is HTML, whose own words aren't the article's
    def articles
      columns = %i[ headline subheadline author body ]
      condition = columns.map { |column| "editions.#{ column } LIKE :pattern ESCAPE '\\'" }.join( " OR " )
      editions = Edition.published.joins( :article ).merge( Article.published ).includes( :article ).where( condition, pattern: pattern )
      editions = editions.lazy.select { |edition| [ edition.headline, edition.subheadline, edition.author, edition.text.text ].any? { |words| words.to_s.downcase.include?( query.downcase ) } }
      # the one in the visitor's own language, when several are found
      editions.sort_by { |edition| edition.language == Current.language ? 0 : 1 }.uniq( &:article_id ).first( LIMIT_PER_KIND ).map do |edition|
        Result.new( kind: "article", title: edition.headline.presence || edition.article.identifier, detail: excerpt( edition.subheadline.presence || edition.text.text ), path: routes.article_path( edition.article ), image: edition.thumbnail&.[]( "src" ) )
      end
    end

    # an album is found by its own words, by the metadata of a photo in it, or by a passage written in it, and shown
    # once, saying which
    def albums
      found = {}
      # matching( Album.published, :title, :description, :location ).each { |album| found[ album ] ||= excerpt( album.description.presence || album.location ) }
      matching( Album.published, :title, :description, :location ).each { |album| found[ album ] ||= excerpt( album.description.presence || album.place ) }
      matching( Photo.joins( :album ).merge( Album.published ).includes( :album ), :title, :place, :camera, :lens, :author ).each do |photo|
        found[ photo.album ] ||= [ photo.title, photo.place, photo.camera, photo.lens, photo.author ].compact_blank.join( " · " )
      end
      matching( Passage.joins( :album ).merge( Album.published ).includes( :album ), :heading, :body ).each do |passage|
        found[ passage.album ] ||= excerpt( [ passage.heading, passage.body ].find { |part| part.to_s.downcase.include?( query.downcase ) } )
      end

      found.first( LIMIT_PER_KIND ).map do |album, detail|
        Result.new( kind: "album", title: album.title.presence || album.identifier, detail: detail, path: routes.album_path( album ) )
      end
    end

    # a repository is found by its name, by what it is said to be, or by the main language it is written in
    def repositories
      found = all_repositories.select { |repository| [ repository.name, repository.description, language_main( repository ) ].any? { |words| words.to_s.downcase.include?( query.downcase ) } }
      found.first( LIMIT_PER_KIND ).map do |repository|
        Result.new( kind: "repository", title: repository.name, detail: [ repository.description.presence, language_main( repository ) ].compact.join( " · " ), path: routes.repository_path( repository ) )
      end
    end

    def all_repositories
      @all_repositories ||= Setting.current.choice( :code_forks ) == "shown" ? Repository.all : Repository.all.select { |repository| repository.fork_of.blank? }
    end

    def language_main( repository )
      share = repository.languages( repository.branch_default.sha ).first
      Language.find( share.language ).name if share
    end

    # a place is found by its name, by its kind, or by what its file tells of it
    def places
      written( Place.published.latest_first, :name, :kind, :text ).map do |place|
        Result.new( kind: "place", title: place.name, detail: [ place.kind, place.dates_label, excerpt( place.text ).presence ].compact.join( " · " ), path: routes.map_path( position: place ) )
      end
    end

    def prints
      matching( Print.published, :title ).map do |print|
        Result.new( kind: "print", title: print.title.presence || print.identifier, detail: nil, path: routes.print_path( print ) )
      end
    end
end

#	search.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
