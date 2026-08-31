require "net/http"
require "open3"

# Karl's public repositories on GitHub, copied to storage/repositories, where the code part reads them, and kept up to date. Nothing but their branches and tags is copied: the pull requests of others stay on GitHub.
# One that is no longer public there is no longer shown here: it is put aside in storage/repositories/former, nothing being deleted
class Mirror
  LIST = "https://api.github.com/users/kvpb/repos?per_page=100&page=%d".freeze
  REPOSITORY = "https://api.github.com/repos/kvpb/%s".freeze
  PER_PAGE = 100

  cattr_accessor :address, default: "https://github.com/kvpb/%s.git"

  # false when GitHub doesn't answer: what is here then stays as it is
  def update
    repositories = list
    return false if repositories.nil?

    repositories.each { |repository| copy( repository ) }
    names = repositories.pluck( "name" )
    Repository.names.each { |name| put_aside( name ) unless names.include?( name ) }
    true
  end

  private
    def list
      repositories, page = [], 0
      loop do
        found = ask( format( LIST, page += 1 ) )
        return nil unless found.is_a?( Array )

        repositories += found
        return repositories if found.size < PER_PAGE
      end
    end

    def ask( address )
      uri = URI( address )
      request = Net::HTTP::Get.new( uri, "Accept" => "application/vnd.github+json", "User-Agent" => "mirror" )
      response = Net::HTTP.start( uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 30 ) { |http| http.request( request ) }
      JSON.parse( response.body ) if response.is_a?( Net::HTTPSuccess )
    rescue StandardError => error
      Rails.logger.warn( "Mirror: #{ address }: #{ error.message }" )
      nil
    end

    # a new one is written beside the others under a name that isn't read, and takes its own once it is whole
    def copy( repository )
      name = repository.fetch( "name" )
      path = Repository.root.join( "#{ name }.git" )
      place = path.directory? ? path : Repository.root.join( ".#{ name }.new" )
      place.mkpath
      git( place, "init", "--bare", "--quiet" ) unless place.join( "HEAD" ).file?
      git( place, "fetch", "--quiet", "--force", "--prune", format( address, name ), "+refs/heads/*:refs/heads/*", "+refs/tags/*:refs/tags/*" )
      git( place, "symbolic-ref", "HEAD", "refs/heads/#{ repository.fetch( "default_branch" ) }" )
      place.join( "description" ).write( repository[ "description" ].to_s )
      place.join( "fork" ).write( ask( format( REPOSITORY, name ) )&.dig( "parent", "full_name" ).to_s ) if repository[ "fork" ] && !place.join( "fork" ).size?
      place.rename( path ) unless place == path
    rescue StandardError => error # the others are copied all the same
      Rails.logger.warn( "Mirror: #{ name }: #{ error.message }" )
    end

    def put_aside( name )
      former = Repository.root.join( "former" )
      former.mkpath
      Repository.root.join( "#{ name }.git" ).rename( former.join( "#{ name } #{ Time.current.strftime( "%Y-%m-%d %H%M%S" ) }.git" ) )
    end

    def git( place, *words )
      _, error, status = Open3.capture3( Repository::ENVIRONMENT, "git", "--git-dir=#{ place }", "-c", "http.lowSpeedLimit=1000", "-c", "http.lowSpeedTime=60", *words )
      raise error.strip unless status.success?
    end
end

#	mirror.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
