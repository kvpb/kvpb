require "test_helper"

class SkillsControllerTest < ActionDispatch::IntegrationTest
  # since 2026-12-22 the lists are written in the code (app/models/resume.rb): the back end routes are commented out in config/routes.rb, and their tests are kept here, commented out too
  test "there is no back end form for the lists any more" do
    get "/backend/skills/new"
    assert_response :not_found
  end

  # test "new requires a signed-in admin" do
  #   get new_skill_path
  #   assert_redirected_to root_path

  #   sign_in_as( users( :two ) )
  #   get new_skill_path
  #   assert_redirected_to root_path
  # end

  # test "create requires a signed-in admin" do
  #   assert_no_difference( "Skill.count" ) do
  #     post skills_path, params: { skill: { category: "aptitudes_skills", name: "Rigor" } }
  #   end
  # end

  # test "an admin can create a skill" do
  #   sign_in_as( users( :one ) )

  #   assert_difference( "Skill.count", 1 ) do
  #     post skills_path, params: { skill: { category: "aptitudes_skills", name: "Rigor" } }
  #   end

  #   assert_redirected_to gettoknowandcontact_path
  # end

  # test "an admin can update a skill" do
  #   sign_in_as( users( :one ) )
  #   skill = Skill.create!( category: :aptitudes_skills, name: "Rigor" )

  #   patch skill_path( skill ), params: { skill: { name: "Precision" } }

  #   assert_equal "Precision", skill.reload.name
  # end

  # test "an admin can delete a skill" do
  #   sign_in_as( users( :one ) )
  #   skill = Skill.create!( category: :aptitudes_skills, name: "Rigor" )

  #   assert_difference( "Skill.count", -1 ) do
  #     delete skill_path( skill )
  #   end
  # end
end

#	skills_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
