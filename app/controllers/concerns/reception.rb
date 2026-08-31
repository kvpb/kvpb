# The files handed over to a part of the site, the journal's or the map's, from the file picker of its back end, each with what the browser told of it: when it was last changed, and its digest, for the server to tell that it came in whole. The controller that includes it is named after what a file becomes
module Reception
  extend ActiveSupport::Concern

  included do
    around_action :use_time_zone, only: :create
  end

  def create
    details = JSON.parse( params[ :details ].presence || "[]" )
    received = Array( params[ :files ] ).compact_blank.each_with_index.map { |file, i| receive( file, details[ i ] || {} ) }
    refused = received.compact
    redirect_to url_for( action: :index ), received.empty? ? { alert: "No file." } : refused.any? ? { alert: refused.join( " " ) } : { notice: "#{ helpers.pluralize( received.length, "file" ) } received." }
  end

  private
    # what is wrong with a file, and nothing when nothing is
    def receive( file, detail )
      written_at = Time.zone.at( Rational( detail[ "written_at" ], 1000 ) ) if detail[ "written_at" ]
      controller_name.classify.constantize.receive( file.original_filename, file.read, written_at: written_at, sha256: detail[ "sha256" ] )
      nil
    rescue Folder::Damaged, WordDocument::Unreadable, PlaceFile::Unreadable => error
      "#{ file.original_filename }: #{ error.message }"
    end

    # a date with no time zone is one of the place the file is sent from
    def use_time_zone( &action )
      zone = ActiveSupport::TimeZone[ params[ :time_zone ].to_s ] if params[ :time_zone ].present?
      Time.use_zone( zone || Time.zone, &action )
    end

    # a file, back, as it came in
    def give_back( folder, name, sha256 )
      response.headers[ "Repr-Digest" ] = "sha-256=:#{ [ [ sha256 ].pack( "H*" ) ].pack( "m0" ) }:"
      send_data folder.read( name ), filename: name, type: "application/octet-stream"
    end
end

#	reception.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
