class Article < ApplicationRecord
  has_many :comments, dependent: :destroy
  has_one_attached :cover_image
  # the files an article is read from; it holds itself what is the same in all of them, its address, its comments, its place on the front page, and the text of the one it is served in by default, for whatever looks for it there
  has_many :editions, dependent: :destroy

  before_validation :assign_identifier, if: -> { identifier.blank? && headline.present? }

  # an article may have no title (Karl, 2026-12-23: "si c'est sans titre, ce sera sans titre")
  # validates :headline, presence: true
  validates :body, presence: true, if: :published_at?
  validates :identifier, presence: true, uniqueness: true

  scope :published, -> { where.not( published_at: nil ).where( published_at: ..Time.current ).order( published_at: :desc ) }
  scope :draft, -> { where( published_at: nil ) }

  # What an editor actually does with a front page: a ranked article is placed by hand and comes
  # first, everything unranked falls in behind it newest-first, which is where an article sits until
  # it's worth moving. `front_page_rank IS NULL` sorts false (0) before true (1), putting the ranked
  # ones ahead — spelled that way rather than as NULLS LAST, which only some SQLite builds accept.
  # COALESCE lets a draft, which has no published_at, fall back on when it was written, so the
  # admin's own view of the page stays in a sane order instead of collapsing every draft together
  scope :front_page_ordered, -> {
    order( Arel.sql( "front_page_rank IS NULL, front_page_rank ASC, COALESCE( published_at, created_at ) DESC" ) )
  }

  # the languages an article is served in when it isn't in the guest's own, in this order (Karl, 2026-12-23)
  LANGUAGES = %w[ en fr de ].freeze

  # an address no other article has, from the name or the title of a file
  def self.identifier_for( words )
    base = words.presence || "no-title"
    base = "pictures-2" if base == "pictures"
    candidate = base
    suffix = 1
    candidate = "#{ base }-#{ suffix += 1 }" while exists?( identifier: candidate )
    candidate
  end

  # the text of the article for a guest, in their language if there is one, and its latest version in it
  def edition_for( language )
    out = editions.select( &:published? ).sort_by( &:published_at ).reverse
    [ language, *LANGUAGES ].each do |tag|
      found = out.find { |edition| edition.language == tag }
      return found if found
    end
    out.first
  end

  # the day the text a guest reads was last updated, if it ever was
  def updated_for( edition )
    out = editions.select { |other| other.published? && other.language == edition.language }
    edition.local( edition.published_at ).to_date if 1 < out.length
  end

  # an article is as old as the oldest of its files, and out of the journal as long as none is published
  def follow_editions
    editions.reset
    out = editions.select { |edition| edition.published_at && edition.replaced_at.nil? }
    edition = edition_for( nil ) || out.min_by( &:published_at ) || editions.max_by( &:received_at )
    return unless edition
    oldest = out.min_by( &:dated_at )
    update!( headline: edition.headline.to_s, subheadline: edition.subheadline, kicker: ( edition.kind unless edition.kind == "article" ), body: edition.body, published_at: oldest&.dated_at, published_on: oldest&.dated_on )
  end

  def discard_without_editions
    editions.reset
    destroy! if editions.none? && comments.none?
  end

  def to_param
    identifier
  end

  def published?
    published_at.present? && published_at <= Time.current
  end

  private
    def assign_identifier
      base = headline.parameterize
      candidate = base
      suffix = 1
      while Article.where( identifier: candidate ).where.not( id: id ).exists?
        suffix += 1
        candidate = "#{base}-#{suffix}"
      end
      self.identifier = candidate
    end
end

#	article.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
