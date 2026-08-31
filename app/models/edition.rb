# One file of the journal, read: an article, in one language, as it was when the file was handed over. A later one, on the same article in the same language, is an update of it
class Edition < ApplicationRecord
  belongs_to :article

  validates :file_name, presence: true, uniqueness: true
  validates :kind, inclusion: { in: Manuscript::KINDS.keys }

  scope :waiting, -> { where( published_at: nil, replaced_at: nil ) }
  scope :published, -> { where( published_at: ..Time.current, replaced_at: nil ) }
  scope :scheduled, -> { where( published_at: Time.current.., replaced_at: nil ) }

  after_destroy_commit { JournalFolder.delete( file_name ) }

  # puts a file in the folder and reads it. What comes back is its edition, or nothing for a picture, which is only kept beside the texts
  def self.receive( name, bytes, written_at: nil, sha256: nil )
    extension = File.extname( name ).downcase
    raise WordDocument::Unreadable, "The journal doesn’t read #{ extension.presence || "a file without an extension" }." unless ( Manuscript::EXTENSIONS + Manuscript::EXTENSIONS_PICTURE ).include?( extension )
    # a file that can't be read isn't kept
    Manuscript.new( name, bytes ) if Manuscript::EXTENSIONS.include?( extension )
    file_name = JournalFolder.put( name, bytes, written_at: written_at, sha256: sha256 )
    return if Manuscript::EXTENSIONS_PICTURE.include?( extension )
    find_by( file_name: file_name ) || new( file_name: file_name, received_at: Time.current, zone: Time.zone.tzinfo.name ).tap( &:read_file )
  end

  # takes from the file, again if need be, all that is told of the article in it, and leaves the article itself out of the journal until it is published
  def read_file
    Time.use_zone( zone ) do
      written_at = File.mtime( JournalFolder.path( file_name ) ).in_time_zone
      assign_attributes( manuscript_attributes( Manuscript.new( file_name, JournalFolder.read( file_name ), written_at: written_at, received_at: received_at.in_time_zone, raw: Setting.current.choice( :journal_text_file ) == "raw", address: method( :address_of_picture ) ) ) )
    end
    self.sha256 = JournalFolder.digest( file_name )
    self.article ||= Article.find_by( identifier: @identifier ) || Article.create!( headline: headline.to_s, subheadline: subheadline, identifier: Article.identifier_for( @identifier ) )
    save!
  end

  # comes out at once, or on its own date when that is still to come
  def publish
    update!( published_at: [ Time.current, dated_at ].max )
    article.follow_editions
  end

  # a file sent again may take the place of the former one, which then counts for nothing any more, instead of being an update of it; the former file stays in the folder until it is deleted
  def take_place_of( edition )
    transaction do
      edition.update!( replaced_at: Time.current )
      former = article
      update!( article: edition.article )
      former.discard_without_editions
    end
    article.follow_editions
  end

  def move_to( other )
    return if other == article
    former = article
    update!( article: other || Article.create!( headline: headline.to_s, subheadline: subheadline, identifier: Article.identifier_for( headline&.parameterize ) ) )
    former.discard_without_editions
    [ former, article ].reject( &:destroyed? ).each( &:follow_editions )
  end

  def discard
    destroy!
    article.discard_without_editions
    article.follow_editions unless article.destroyed?
  end

  # a moment, by the clocks of the place the file came from
  def local( moment )
    moment.in_time_zone( zone )
  end

  def published?
    published_at.present? && published_at <= Time.current && replaced_at.nil?
  end

  def scheduled?
    published_at.present? && Time.current < published_at
  end

  def text
    @text ||= Nokogiri::HTML5.fragment( body.to_s )
  end

  # the first picture of the text, which stands at the head of the article in the paper
  def thumbnail
    return @thumbnail if defined?( @thumbnail )
    @thumbnail = text.at_css( "img" )
  end

  def words
    @words ||= text.text.split.length
  end

  # the beginning of the text, its paragraphs only, up to a number of words; those of a Word file may be a page further in
  def beginning( words )
    count = 0
    blocks = text.element_children.flat_map { |block| block.name == "div" && block[ "class" ] != "raw" ? block.element_children.to_a : block }
    blocks.select { |block| block[ "class" ] == "raw" || ( block.name == "p" && block[ "class" ] != "subtitle" ) }.take_while { |block| ( count < words ).tap { count += block.text.split.length } }
  end

  private
    def manuscript_attributes( manuscript )
      @identifier = manuscript.identifier
      { headline: manuscript.headline, subheadline: manuscript.subheadline, author: manuscript.author, correction: manuscript.correction, language: manuscript.language, kind: manuscript.kind, body: manuscript.body, patch: manuscript.patch, found: manuscript.found, dated_at: manuscript.dated_at, dated_on: manuscript.dated_at.to_date }
    end

    # a Word file holds its own pictures, any other text only names those that are beside it in the folder
    def address_of_picture( name )
      routes = Rails.application.routes.url_helpers
      file_name.downcase.end_with?( ".docx" ) ? routes.document_picture_path( document: file_name, name: name ) : routes.journal_picture_path( name: name )
    end
end

#	edition.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
