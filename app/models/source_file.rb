# A file of a repository as its page shows it: what it is, and its lines, colored
class SourceFile
  PICTURES = { ".avif" => "image/avif", ".gif" => "image/gif", ".ico" => "image/x-icon", ".jpeg" => "image/jpeg", ".jpg" => "image/jpeg", ".png" => "image/png", ".svg" => "image/svg+xml", ".webp" => "image/webp" }.freeze

  attr_reader :entry
  delegate :name, :path, :size, to: :entry

  def initialize( repository, sha, entry )
    @repository = repository
    @sha = sha
    @entry = entry
  end

  def bytes
    @bytes ||= @repository.read( @sha, path )
  end

  def text
    @text ||= @repository.text_of( bytes ).gsub( /\r\n?/, "\n" )
  end

  def type
    PICTURES[ File.extname( name ).downcase ]
  end

  def picture?
    type.present?
  end

  # too large to be shown, or not made of letters
  def shown?
    size <= Repository::SIZE_SHOWN && !binary?
  end

  def binary?
    return false if bytes.byteslice( 0, 2 ).in?( [ "\xFF\xFE".b, "\xFE\xFF".b ] )

    bytes.byteslice( 0, 8000 ).include?( "\0" )
  end

  def language
    @language ||= Language.of( path, text.lines.first )
  end

  def markdown?
    language&.id == :markdown
  end

  # the last line's own end isn't one more line
  def lines
    @lines ||= Rails.cache.fetch( [ "source", 1, entry.sha, language&.syntax ], expires_in: 60.days ) { Syntax.lines( text.delete_suffix( "\n" ), language&.syntax ).map( &:to_str ) }.map( &:html_safe )
  end

  def count_lines
    text.empty? ? 0 : lines.size
  end

  # those that aren't blank
  def count_lines_filled
    text.each_line.count( &:present? )
  end
end

#	source_file.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
