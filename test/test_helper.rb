ENV[ "RAILS_ENV" ] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"
require_relative "test_helpers/image_test_helper"
require_relative "test_helpers/word_test_helper"
require_relative "test_helpers/repository_test_helper"
require_relative "test_helpers/map_test_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize( workers: :number_of_processors )

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
    include ImageTestHelper
    include RepositoryTestHelper
    include MapTestHelper

    parallelize_teardown { RepositoryTestHelper.clean }
    Minitest.after_run { RepositoryTestHelper.clean }

    # The journal's folder is the tests' own, and so are the map's and that of the repositories, and nothing of them is left afterwards. They are from before the first test, not from the beginning of each: one that fails before it has begun is cleaned up after too, and what is deleted then must not be the site's
    def self.keep_files_apart
      JournalFolder.root = Rails.root.join( "tmp/storage/journal_#{ Process.pid }" )
      JournalFolder.log = Rails.root.join( "tmp/storage/journal_#{ Process.pid }.log" )
      MapFolder.root = Rails.root.join( "tmp/storage/map_#{ Process.pid }" )
      MapFolder.log = Rails.root.join( "tmp/storage/map_#{ Process.pid }.log" )
      Repository.root = Rails.root.join( "tmp/storage/repositories_#{ Process.pid }" )
    end

    keep_files_apart
    parallelize_setup { ActiveSupport::TestCase.keep_files_apart }

    teardown do
      FileUtils.rm_rf( [ JournalFolder.root, JournalFolder.log, MapFolder.root, MapFolder.log, Repository.root ] )
    end
  end
end

#	test_helper.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
