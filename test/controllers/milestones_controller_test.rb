require "test_helper"

class MilestonesControllerTest < ActionDispatch::IntegrationTest
  # since 2026-12-22 the timeline is written in the code (app/models/resume.rb): the back end routes are commented out in config/routes.rb, and their tests are kept here, commented out too
  test "there is no back end form for the timeline any more" do
    get "/backend/milestones/new"
    assert_response :not_found
  end

  # test "new requires a signed-in admin" do
  #   get new_milestone_path
  #   assert_redirected_to root_path

  #   sign_in_as( users( :two ) )
  #   get new_milestone_path
  #   assert_redirected_to root_path
  # end

  # test "create requires a signed-in admin" do
  #   assert_no_difference( "Milestone.count" ) do
  #     post milestones_path, params: { milestone: { title: "Title", organization: "Org", starts_on: Date.current } }
  #   end
  # end

  # test "an admin can create a milestone" do
  #   sign_in_as( users( :one ) )

  #   assert_difference( "Milestone.count", 1 ) do
  #     post milestones_path, params: { milestone: { title: "Title", organization: "Org", starts_on: Date.current } }
  #   end

  #   assert_redirected_to gettoknowandcontact_path
  # end

  # test "an admin can update a milestone" do
  #   sign_in_as( users( :one ) )
  #   milestone = Milestone.create!( title: "Title", organization: "Org", starts_on: Date.current )

  #   patch milestone_path( milestone ), params: { milestone: { title: "Updated title" } }

  #   assert_equal "Updated title", milestone.reload.title
  # end

  # test "an admin can hide a milestone from the timeline, and the page then leaves it out" do
  #   sign_in_as( users( :one ) )
  #   milestone = Milestone.create!( title: "Kept back", organization: "Org", starts_on: Date.current )

  #   get root_path
  #   assert_select ".timeline_title", text: "Kept back"

  #   patch milestone_path( milestone ), params: { milestone: { hidden: "1" } }
  #   assert milestone.reload.hidden?

  #   get root_path
  #   assert_select ".timeline_title", text: "Kept back", count: 0
  # end

  # test "an admin can delete a milestone" do
  #   sign_in_as( users( :one ) )
  #   milestone = Milestone.create!( title: "Title", organization: "Org", starts_on: Date.current )

  #   assert_difference( "Milestone.count", -1 ) do
  #     delete milestone_path( milestone )
  #   end
  # end
end

#	milestones_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
