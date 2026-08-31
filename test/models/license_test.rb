require "test_helper"

class LicenseTest < ActiveSupport::TestCase
  test "a license is known by what only it says, however its lines are cut" do
    assert_equal "MIT", License.name_of( "Copyright 2020\n\nPermission is hereby granted, free of\ncharge, to any person   obtaining\n a copy" )
    assert_equal "HPND", License.name_of( RepositoryTestHelper::LICENSE )
    assert_equal "GNU GPL 3", License.name_of( "                    GNU GENERAL PUBLIC LICENSE\n                       Version 3, 29 June 2007" )
    assert_equal "BSD, 3 clauses", License.name_of( "Redistribution and use in source and binary forms, with or without\nmodification … may be used to endorse or promote products derived from" )
    assert_equal "BSD, 2 clauses", License.name_of( "Redistribution and use in source and binary forms, with or without modification" )
    assert_nil License.name_of( "All rights reserved." )
  end
end

#	license_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
