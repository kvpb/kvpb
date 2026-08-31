# The code part, as a visitor reads it: the repositories, and in each of them what git knows of it. Nothing here writes
class RepositoriesController < ApplicationController
  PER_PAGE = 10
  ARCHIVES = { ".tar.gz" => [ "tar.gz", "application/gzip" ], ".zip" => [ "zip", "application/zip" ] }.freeze

  # the extension at the end of an address is the file's, not the page's
  before_action { request.formats = [ :html ] }
  before_action :redirect_if_empty
  before_action :set_repository, except: :index
  before_action :set_place, only: %i[ tree blob raw blame commits ]

  rescue_from( Repository::Missing ) { raise ActiveRecord::RecordNotFound }

  def index
    repositories = Repository.all
    repositories = repositories.select { |repository| repository.fork_of.blank? } if helpers.choice( :code_forks ) == "hidden"
    @pages = [ repositories.size.fdiv( PER_PAGE ).ceil, 1 ].max
    @page = params[ :page ].to_i.clamp( 1, @pages )
    @repositories = repositories.slice( ( @page - 1 ) * PER_PAGE, PER_PAGE )
  end

  def show
    @revision, @sha, @path = @repository.branch_default.name, @repository.branch_default.sha, ""
    @entries = @repository.tree( @sha )
    render :tree
  end

  def tree
    return redirect_to( address( :blob ) ) if @repository.kind( @sha, @path ) == :blob

    @entries = @repository.tree( @sha, @path )
  end

  def blob
    return redirect_to( address( :tree ) ) if @repository.kind( @sha, @path ) == :tree

    set_file
    # a text to be read is shown as it reads, its code one step away, as on GitHub
    @formatted = @file.markdown? && @file.shown? && params[ :plain ].blank?
  end

  def blame
    set_file
    raise Repository::Missing, "nothing to tell of #{ @path }" unless @file.shown?

    @runs = @repository.blame( @sha, @path )
  end

  # The bytes themselves. Whatever they are, they are opened as nothing that could act on the page of a visitor
  def raw
    set_file
    response.headers[ "Content-Security-Policy" ] = "default-src 'none'; style-src 'unsafe-inline'; sandbox"
    response.headers[ "X-Content-Type-Options" ] = "nosniff"
    if @file.picture?
      send_data @file.bytes, type: @file.type, disposition: :inline, filename: @file.name
    elsif @file.binary?
      send_data @file.bytes, type: "application/octet-stream", disposition: :attachment, filename: @file.name
    else
      send_data @file.bytes, type: "text/plain#{ "; charset=utf-8" if @file.bytes.dup.force_encoding( Encoding::UTF_8 ).valid_encoding? }", disposition: :inline, filename: @file.name
    end
  end

  def commits
    @page = [ params[ :page ].to_i, 1 ].max
    @commits, @more = @repository.commits( @sha, @path, page: @page )
    raise Repository::Missing, "no commit" if @commits.empty?
  end

  def commit
    @commit = @repository.commit( @repository.resolve( params[ :number ] ) )
    @revision, @sha, @path = @commit.sha, @commit.sha, ""
    @changes = @repository.changes( @commit.sha )
  end

  def branches
    set_default
  end

  def tags
    set_default
  end

  def contributors
    set_default
    @contributors = @repository.contributors( @sha )
  end

  def search
    set_default
    @words = params[ :q ].to_s.squish.first( 100 )
    @found = @repository.search( @sha, @words ).group_by( &:first )
  end

  def archive
    extension = ARCHIVES.keys.find { |ending| params[ :address ].end_with?( ending ) }
    raise Repository::Missing, "no such archive" if extension.nil?

    revision, sha, rest = @repository.locate( params[ :address ].delete_suffix( extension ) )
    raise Repository::Missing, "no such archive" if rest.present?

    format, type = ARCHIVES[ extension ]
    name = "#{ @repository.name }-#{ revision.tr( "/", "-" ) }"
    send_data @repository.archive( sha, format, name ), type: type, disposition: :attachment, filename: "#{ name }#{ extension }"
  end

  private
    def redirect_if_empty
      redirect_to root_path if Repository.none? && !admin?
    end

    def set_repository
      @repository = Repository.find( params[ :repository ] )
      raise Repository::Missing, "#{ @repository.name } is empty" if @repository.empty?
    end

    def set_default
      @revision, @sha, @path = @repository.branch_default.name, @repository.branch_default.sha, ""
    end

    def set_place
      @revision, @sha, @path = @repository.locate( params[ :address ].presence || @repository.branch_default.name )
    end

    def set_file
      entry = @repository.entry( @sha, @path )
      raise Repository::Missing, "#{ @path } isn't a file" unless entry.kind == :blob

      @file = SourceFile.new( @repository, @sha, entry )
    end

    def address( action )
      url_for( action: action, repository: @repository, address: [ @revision, @path ].compact_blank.join( "/" ), only_path: true )
    end
end

#	repositories_controller.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
