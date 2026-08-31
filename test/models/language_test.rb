require "test_helper"

class LanguageTest < ActiveSupport::TestCase
  test "a file's language is that of its name, of its extension or of the program it asks for" do
    {
      "a/b.c" => :c, "b.H" => :c, "Makefile" => :make, "x/Dockerfile" => :docker, ".vimrc" => :vim, ".zshrc" => :shell, "Gemfile" => :ruby, "a.html.erb" => :erb, "readme.MD" => :markdown, "a.svg" => :xml
    }.each { |path, id| assert_equal id, Language.of( path )&.id, path }
    { "#!/bin/bash -e\n" => :shell, "#!/usr/bin/env python3\n" => :python, "#!/usr/bin/env -S ruby -w\n" => :ruby, "#!/usr/bin/lua\n" => :lua }.each { |line, id| assert_equal id, Language.of( "script", line )&.id, line }
    [ "LICENSE", "notes.txt", "a.unknown", ".gitignore" ].each { |path| assert_nil Language.of( path ), path }
  end

  test "each that counts has a color in the stylesheet, and no two the same name" do
    styles = Rails.root.join( "app/assets/stylesheets/code.css" ).read

    Language::ALL.select( &:counted ).each { |language| assert styles.include?( ".language_#{ language.id }" ), language.name }
    names = Language::ALL.flat_map( &:names )
    assert_equal names.uniq, names
    assert_equal Language::ALL.map( &:id ).uniq.size, Language::ALL.size
  end
end

#	language_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
