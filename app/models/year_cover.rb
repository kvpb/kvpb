# The photograph Karl chose by hand to stand for one page of the gallery on the map of the years — see YearMap. A page has none
# until he picks one; then the map shows his choice, where it would otherwise show the picture visitors have looked at longest.
# The albums with no date at all, which have no year to be numbered by, have a cover of their own all the same: the one whose
# year is nothing. So have the featured works, page zero, which are no year either: the one whose year is 0, a year there never was
class YearCover < ApplicationRecord
  FEATURED = 0

  belongs_to :photo

  validates :year, uniqueness: true
  validate :photo_belongs_to_the_page

  # Each cover's photograph, by the page it stands for, keyed the way YearMap keys its pages: a number, :undated or :featured
  def self.photo_ids
    all.to_h { |cover| [ cover.page, cover.photo_id ] }
  end

  # What a page of the gallery — a year, :undated or :featured — is kept under
  def self.key_of( page )
    case page
    when YearMap::UNDATED then nil
    when YearMap::FEATURED then FEATURED
    else page
    end
  end

  # The cover of a page of the gallery, as that page is named, or nothing if there is none
  def self.of( page )
    find_by( year: key_of( page ) )
  end

  # The page this cover stands for, as the map names it
  def page
    case year
    when nil then YearMap::UNDATED
    when FEATURED then YearMap::FEATURED
    else year
    end
  end

  private
    # A page is shown by a photograph of its own: the featured works by one of a featured album's, a year or the undated by one of an
    # album taken then, a featured work's included, which is shown on the page of its year as well. Which page a photograph belongs to
    # is its album's, as everywhere on the map
    def photo_belongs_to_the_page
      return if photo.nil?
      album = photo.album
      return if page == YearMap::FEATURED ? album.featured? : album.taken_until&.year == year
      errors.add( :photo, page == YearMap::FEATURED ? "must be one of the featured works' own photographs" : "must be one of that year's own photographs" )
    end
end

#	year_cover.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
