# One file of the map, read: the places in it. The same file sent again, under the same name, is a new version of it, whose places take the place of the former ones once it is published
class Gazetteer < ApplicationRecord
  has_many :places, -> { order( :position ) }, dependent: :delete_all

  validates :file_name, presence: true, uniqueness: true

  scope :waiting, -> { where( published_at: nil, replaced_at: nil ) }
  scope :published, -> { where( published_at: ..Time.current, replaced_at: nil ) }

  after_destroy_commit { MapFolder.delete( file_name ) }

  # puts a file in the folder and reads it
  def self.receive( name, bytes, written_at: nil, sha256: nil )
    extension = File.extname( name ).downcase
    raise PlaceFile::Unreadable, "The map doesn’t read #{ extension.presence || "a file without an extension" }." unless PlaceFile::EXTENSIONS.include?( extension )
    MapFolder.verify( name, bytes, sha256 )
    # a file that can't be read isn't kept
    PlaceFile.new( name, bytes )
    file_name = MapFolder.put( name, bytes, written_at: written_at, sha256: sha256 )
    find_by( file_name: file_name ) || new( file_name: file_name, received_at: Time.current, zone: Time.zone.tzinfo.name ).tap( &:read_file )
  end

  # takes its places from the file, again if need be
  def read_file
    file = Time.use_zone( zone ) { PlaceFile.new( file_name, MapFolder.read( file_name ) ) }
    transaction do
      update!( sha256: MapFolder.digest( file_name ), left_out: file.left_out )
      places.destroy_all
      identifiers = Place.where.not( gazetteer: [ self, *versions ] ).distinct.pluck( :identifier ).to_set
      file.points.each_with_index do |point, i|
        places.create!( identifier: Place.identifier_for( point.name, identifiers ), position: i, starts_on: point.days&.first, ends_on: point.days&.last, **point.to_h.except( :days ) )
      end
    end
  end

  # the other files that came in under the same name
  def versions
    name = MapFolder.name_sent( file_name )
    self.class.where.not( id: id ).select { |other| MapFolder.name_sent( other.file_name ) == name }
  end

  # comes out in place of the version that is out, if there is one; a former one may come back the same way
  def publish
    transaction do
      versions.select( &:published? ).each { |former| former.update!( replaced_at: Time.current ) }
      update!( published_at: Time.current, replaced_at: nil )
    end
  end

  def published?
    published_at.present? && replaced_at.nil?
  end

  def waiting?
    published_at.nil? && replaced_at.nil?
  end

  # a moment, by the clocks of the place the file came from
  def local( moment )
    moment.in_time_zone( zone )
  end
end

#	gazetteer.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
