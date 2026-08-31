require "test_helper"

class SyntaxTest < ActiveSupport::TestCase
  SAMPLES = {
    c: "#include <stdio.h>\n/* a\n b */\nint main( void ) { char *s = \"<&>\"; return ( 0x1F ); } // end",
    cpp: "#include <vector>\nnamespace a { template < typename T > class B : public C { public: B() noexcept; }; }\nint f( int x )\n{\n\treturn x; /* < */\n}",
    rust: "#[derive(Debug)]\nfn main() { let mut a: Vec<u8> = vec![1, 2]; println!(\"{}\", a.len()); } // <",
    go: "package main\nimport \"fmt\"\nfunc main() { x := `a\n<b>`; fmt.Println( x ) }",
    python: "#!/usr/bin/env python3\n@wraps\ndef f( a, b=1 ):\n\t\"\"\"doc\n\tstring\"\"\"\n\treturn f\"{ a }\" if b is None else lambda x: x # <",
    lua: "local x = { \"a\", 'b' } -- <c>\nfunction f( y ) return y ~= nil end --[[ long\ncomment ]]",
    applescript: "on f( x )\n\tset y to x as text -- <c>\n\tdo shell script \"ls\" (* a\nb *)\nend f",
    r: "f <- function( x, ... ) { x[ 1 ] <- '<a>' # c\n}",
    ruby: "# <c>\nclass A < B\n  attr_reader :x\n  def y( z ) = \"\#{ z } <\" + %w[ a b ].join( ?, )\nend\n__END__\nafter",
    erb: "<%# a comment %>\n<div class=\"<%= b %>\">\n<% if c %>&amp;<% end %>\n</div>",
    javascript: "import { a } from \"b\"\nconst c = async ( d ) => { await `x${ d + 1 }<`; return /e[/]f/g.test( d ) } // <",
    html: "<!doctype html>\n<p title='a < b'>x &lt; y</p><!-- c\nd --><script>var e = \"</p>\"</script><style>p{ color: red }</style>",
    css: "@media ( max-width: 10px ){\n\t#a .b > c::after{ content: \"<\"; color: #fff !important; } /* d */\n}",
    shell: "#!/bin/sh\nfor f in *.txt; do echo \"$f ${HOME}\" | sed 's/<//'; done # c\ncat <<EOF\n<$x>\nEOF",
    powershell: "param( [string]$Name = \"x\" )\n<# a\nb #>\nGet-ChildItem -Path $Name | Where-Object { $_.Length -gt 1kb } # c",
    batch: "@echo off\nrem <c>\nset \"A=%~dp0b\"\nif exist \"%A%\" goto :end\n:end",
    vim: "\" a comment\nset nocompatible\nif exists( \"g:a\" ) | let g:b = 'c' | endif",
    make: "NAME = a\n$(NAME): b.c\n\t@cc -o $@ $< # <\n.PHONY: all",
    docker: "FROM ruby:3 AS base\nRUN echo \"<a>\" \\\n  && ls\n# c",
    json: "{ \"a<\": [ 1, -2.5e3, true, null, \"b\\\"c\" ] }",
    yaml: "# c\na: &x\n  - \"<b>\"\n  - 1\nd: *x",
    toml: "[a.b]\nc = \"<d>\" # e\nf = [ 1, 2 ]",
    ini: "; c\n[a \"b\"]\n\tc = <d>",
    xml: "<?xml version=\"1.0\"?>\n<a b=\"c\"><!-- d\ne --><![CDATA[ <f> ]]></a>",
    plist: "<?xml version=\"1.0\"?>\n<plist version=\"1.0\"><dict><key>a</key><string>&lt;</string></dict></plist>",
    diff: "--- a\n+++ b\n@@ -1 +1 @@\n-<a>\n+<b>",
    markdown: "# a\n\n**b** `<c>` [d](e)\n\n```ruby\nputs 1\n```",
    nothing: "plain <text> & \"no more\""
  }.freeze

  test "whatever the language, the text is the same once colored, line by line" do
    SAMPLES.each do |language, text|
      lines = Syntax.lines( text, language )

      assert_equal text.count( "\n" ) + 1, lines.size, language
      assert_equal text, lines.map { |line| Nokogiri::HTML5.fragment( line ).text }.join( "\n" ), language
    end
  end

  test "each line is whole by itself, and nothing but spans is in it" do
    SAMPLES.each do |language, text|
      Syntax.lines( text, language ).each do |line|
        assert_equal line.scan( "<span" ).size, line.scan( "</span>" ).size, "#{ language }: #{ line }"
        assert_empty line.scan( /<(?!\/?span)/ ), "#{ language }: #{ line }"
        assert_empty line.scan( /<span(?! class="pl-[a-z\d]+">)/ ), "#{ language }: #{ line }"
      end
    end
  end

  test "every language that is known has its rules" do
    Language::ALL.each { |language| assert Syntax.lines( "a = 1", language.syntax ).one?, language.name }
  end

  test "words are colored as GitHub colors them" do
    assert_equal "<span class=\"pl-k\">return</span> <span class=\"pl-c1\">0</span>; <span class=\"pl-c\">// a</span>", Syntax.lines( "return 0; // a", :c ).first
    assert_equal "<span class=\"pl-k\">def</span> <span class=\"pl-en\">f</span>", Syntax.lines( "def f", :ruby ).first
    assert_equal [ "<span class=\"pl-c\">/* a</span>", "<span class=\"pl-c\">b */</span>" ], Syntax.lines( "/* a\nb */", :c )
  end

  test "an endless string or comment ends with the text" do
    [ [ "\"" * 3_001, :c ], [ "/*#{ "*" * 20_000 }", :c ], [ "'#{ "\\" * 20_001 }", :javascript ], [ "<" * 5_000, :html ], [ "`${" * 2_000, :javascript ], [ "$(" * 3_000, :shell ] ].each do |text, language|
      started = Process.clock_gettime( Process::CLOCK_PROCESS_CPUTIME_ID )
      assert_equal text, Nokogiri::HTML5.fragment( Syntax.lines( text, language ).join( "\n" ), max_tree_depth: -1 ).text, language
      assert_operator Process.clock_gettime( Process::CLOCK_PROCESS_CPUTIME_ID ) - started, :<, 3, language
    end
  end
end

#	syntax_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
