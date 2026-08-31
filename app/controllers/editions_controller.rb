class EditionsController < ApplicationController
  before_action :require_admin, except: :picture
  before_action :set_edition, only: %i[show update publish destroy]
  include Reception

  def index
    # an article that has a file waiting comes first, then the latest one a file came in for
    @articles = Article.includes( :editions ).where.associated( :editions ).distinct.sort_by { |article| [ article.editions.any? { |edition| waiting?( edition ) } ? 0 : 1, -article.editions.map { |edition| edition.received_at.to_f }.max ] }
    @log = JournalFolder.lines
  end

  # the file itself, back, as it came in
  def show
    give_back( JournalFolder, @edition.file_name, @edition.sha256 )
  end

  # which article a file is of, when its name didn't tell, and whether it takes the place of a former one
  def update
    if params[ :in_place_of ].present?
      @edition.take_place_of( Edition.find( params[ :in_place_of ] ) )
    elsif params.key?( :article )
      @edition.move_to( Article.find_by( identifier: params[ :article ] ) )
    end
    redirect_to backend_journal_path, notice: "File moved."
  end

  def publish
    @edition.publish
    redirect_to backend_journal_path, notice: @edition.scheduled? ? "It will come out on #{ l( @edition.local( @edition.published_at ), format: :long ) }." : "Published."
  end

  def destroy
    @edition.discard
    redirect_to backend_journal_path, notice: "File deleted."
  end

  # a picture is served like the text it is in: to anyone once that is published, to Karl alone before
  def picture
    name = params[ :name ]
    if params[ :document ]
      edition = Edition.find_by!( file_name: params[ :document ] )
      raise ActiveRecord::RecordNotFound unless edition.published? || admin?
      bytes = WordDocument.new( JournalFolder.read( edition.file_name ) ).picture( name )
    else
      raise ActiveRecord::RecordNotFound unless admin? || Edition.published.where( "body LIKE ? ESCAPE '\\'", "%#{ Edition.sanitize_sql_like( journal_picture_path( name: name ) ) }%" ).exists?
      latest = JournalFolder.latest( name )
      bytes = JournalFolder.read( latest ) if latest
    end
    type = Marcel::MimeType.for( bytes, name: name ) if bytes
    raise ActiveRecord::RecordNotFound unless type&.start_with?( "image/" ) && type != "image/svg+xml"
    # a Word file never changes under its name, a picture may
    params[ :document ] ? expires_in( 1.year, public: !admin? ) : expires_in( 0, public: !admin?, must_revalidate: true )
    send_data bytes, type: type, disposition: "inline"
  end

  private
    def set_edition
      @edition = Edition.find( params[ :id ] )
    end

    def waiting?( edition )
      edition.published_at.nil? && edition.replaced_at.nil?
    end
    helper_method :waiting?
end

#	editions_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
