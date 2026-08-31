# A folder of the server for the files that are handed over to a part of the site, the journal's (JournalFolder) or the map's (MapFolder): byte for byte as they came, all in one directory with none under it, and a log of whatever came in or went out
class Folder
  class Damaged < StandardError; end

  class_attribute :root, :log, instance_accessor: false

  class << self
    # Writes a file under its own name and returns that name. It is written whole under a temporary one first, flushed to the disk, read again and compared, and only then linked to its own, which fails rather than take the place of another file
    def put( name, bytes, written_at: nil, sha256: nil )
      name = clean( name )
      digest = Digest::SHA256.hexdigest( bytes )
      verify( name, bytes, sha256 )
      # the last file of that name sent again is that file; the same text under another name isn't, as the name tells the date, the language or the title
      name_last = latest( name )
      return name_last if name_last && digest( name_last ) == digest

      FileUtils.mkdir_p( root )
      temporary = root.join( ".#{ SecureRandom.hex( 8 ) }" )
      File.open( temporary, "wb" ) do |file|
        file.write( bytes )
        file.fsync
      end
      raise Damaged, "#{ name } was damaged on the disk." if Digest::SHA256.file( temporary ).hexdigest != digest
      File.utime( written_at.to_time, written_at.to_time, temporary ) if written_at
      received_at = Time.current
      name = link( temporary, name, received_at )
      write_log( received_at, "received", name, bytes.bytesize, digest )
      name
    ensure
      File.delete( temporary ) if temporary && File.exist?( temporary )
    end

    # what came has to be what was sent
    def verify( name, bytes, sha256 )
      raise Damaged, "#{ clean( name ) } was damaged on the way." if sha256.present? && sha256 != Digest::SHA256.hexdigest( bytes )
    end

    def read( name )
      File.binread( path( name ) )
    end

    def delete( name )
      return unless exist?( name )
      size, digest = File.size( path( name ) ), digest( name )
      File.delete( path( name ) )
      Setting.current.choice( :files_log ) == "pruned" ? prune_log( name ) : write_log( Time.current, "deleted", name, size, digest )
    end

    def exist?( name )
      name == clean( name ) && File.file?( path( name ) )
    end

    def names
      Dir.exist?( root ) ? Dir.children( root ).reject { |name| name.start_with?( "." ) }.sort : []
    end

    # the last file that came in under a name: a picture sent again is the one the texts that name it show from then on
    def latest( name )
      extension = File.extname( name )
      later = /\A#{ Regexp.escape( name.delete_suffix( extension ) ) }~\d{8}T\d{6}\.\d{9}Z#{ Regexp.escape( extension ) }\z/
      names.grep( later ).max || ( name if exist?( name ) )
    end

    # the name a file was sent under, whatever its version
    def name_sent( name )
      extension = File.extname( name )
      name.delete_suffix( extension ).sub( /~\d{8}T\d{6}\.\d{9}Z\z/, "" ) + extension
    end

    def path( name )
      root.join( clean( name ) )
    end

    def digest( name )
      Digest::SHA256.file( path( name ) ).hexdigest
    end

    # the last lines of the log, the newest first
    def lines( number = 50 )
      File.exist?( log ) ? File.foreach( log, chomp: true ).to_a.last( number ).reverse.map { |line| line.split( "\t" ) } : []
    end

    private
      # a name alone, with no directory in it, nor anything a file would be hidden or a line of the log broken by
      def clean( name )
        name = name.to_s.scrub( "" ).unicode_normalize( :nfc ).split( %r{[/\\]} ).last.to_s.gsub( /[[:cntrl:]]/, "" ).sub( /\A[.\s]+/, "" )
        name.presence || "no name"
      end

      # two files may have one name, a text and a later version of it: the second is then told by the moment it came in, "zion.en~20261225T103000.123456789Z.md"
      def link( temporary, name, received_at )
        File.link( temporary, root.join( name ) )
        name
      rescue Errno::EEXIST
        extension = File.extname( name )
        name = "#{ name.delete_suffix( extension ).sub( /~[\dTZ.]+\z/, "" ) }~#{ received_at.utc.strftime( "%Y%m%dT%H%M%S.%NZ" ) }#{ extension }"
        File.link( temporary, root.join( name ) )
        name
      end

      def write_log( moment, event, name, size, digest )
        File.open( log, "a" ) do |file|
          file.flock( File::LOCK_EX )
          file.write( [ moment.utc.strftime( "%Y-%m-%dT%H:%M:%S.%NZ" ), event, name, size, digest ].join( "\t" ) + "\n" )
        end
      end

      # a file that is deleted is deleted from the log too
      def prune_log( name )
        return unless File.exist?( log )
        File.open( log, "r+" ) do |file|
          file.flock( File::LOCK_EX )
          lines = file.readlines.reject { |line| line.split( "\t" )[ 2 ] == name }
          file.rewind
          file.truncate( 0 )
          file.write( lines.join )
        end
      end
  end
end

#	folder.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
