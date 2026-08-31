require "test_helper"

class SettingTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper
  test "current returns the existing row instead of creating a duplicate" do
    assert_difference( "Setting.count", 0 ) do
      assert_equal settings( :current ), Setting.current
    end
  end

  test "current creates a row when none exists" do
    Setting.delete_all

    assert_difference( "Setting.count", 1 ) do
      setting = Setting.current
      assert_not setting.registration_enabled?
    end
  end

  test "current always has a login_token" do
    assert settings( :current ).login_token.present?
  end

  test "rotating the login token changes it and emails admins" do
    setting = settings( :current )
    previous_token = setting.login_token

    assert_emails 1 do
      setting.rotate_login_token!
    end

    assert_not_equal previous_token, setting.reload.login_token
    assert_equal [ users( :one ).email_address ], ActionMailer::Base.deliveries.last.to
  end

  # test "the word mark leads back to the gallery itself, in the gallery, and in no other part, until the back end says otherwise" do
  #   setting = Setting.current
  #
  #   assert_equal [ "gallery" ], setting.wordmark_stays_in
  #   assert setting.wordmark_stays_in?( "gallery" )
  #   assert setting.wordmark_stays_in?( :gallery )
  #   ( Setting::PARTS - [ "gallery" ] ).each { |part| assert_not setting.wordmark_stays_in?( part ), part }
  # end
  test "the word mark leads back to the front of the site, in every part, until the back end says otherwise — the gallery's flag was un-set, 2026-12-21" do
    setting = Setting.current

    assert_equal [], setting.wordmark_stays_in
    Setting::PARTS.each { |part| assert_not setting.wordmark_stays_in?( part ), part }

    setting.update!( wordmark_stays_in: [ "gallery" ] )
    assert setting.wordmark_stays_in?( "gallery" )
    assert setting.wordmark_stays_in?( :gallery )
    ( Setting::PARTS - [ "gallery" ] ).each { |part| assert_not setting.wordmark_stays_in?( part ), part }
  end

  test "wordmark_stays_in keeps only the names of parts of the site, once each and in the order of the parts, whatever it is given" do
    setting = Setting.current
    setting.update!( wordmark_stays_in: [ "", "map", "nonsense", "journal", "map", :code ] )

    assert_equal [ "journal", "code", "map" ], setting.reload.wordmark_stays_in

    setting.update!( wordmark_stays_in: nil )
    assert_equal [], setting.reload.wordmark_stays_in
  end

  test "the navigation closes by itself in every part of the site but the one about Karl, until the back end says otherwise" do
    setting = Setting.current

    assert_equal Setting::PARTS, setting.nav_closes_itself_in
    assert_not setting.nav_closes_itself_in?( "about" )
    assert_not setting.nav_closes_itself_in?( :about )
    Setting::PARTS.each { |part| assert setting.nav_closes_itself_in?( part ), part }
  end

  test "nav_closes_itself_in keeps only the names of the parts of the site and of the one about Karl, once each and in their order, whatever it is given" do
    setting = Setting.current
    setting.update!( nav_closes_itself_in: [ "", "map", "nonsense", "about", "journal", "map", :code ] )

    assert_equal [ "about", "journal", "code", "map" ], setting.reload.nav_closes_itself_in

    setting.update!( nav_closes_itself_in: nil )
    assert_equal [], setting.reload.nav_closes_itself_in
  end
end

#	setting_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
