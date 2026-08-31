# A language of the code part: its name, whether it counts as code in the share of each, the rules that color it (Syntax) and the names its files have. Its own color is in code.css
class Language
  Entry = Struct.new( :id, :name, :counted, :syntax, :names )

  ALL = [
    Entry.new( :c, "C", true, :c, %w[ .c .h ] ),
    Entry.new( :cpp, "C++", true, :cpp, %w[ .cc .cpp .cxx .hh .hpp .hxx ] ),
    Entry.new( :rust, "Rust", true, :rust, %w[ .rs ] ),
    Entry.new( :go, "Go", true, :go, %w[ .go ] ),
    Entry.new( :python, "Python", true, :python, %w[ .py .pyi .pyw python ] ),
    Entry.new( :cython, "Cython", true, :python, %w[ .pxd .pxi .pyx ] ),
    Entry.new( :lua, "Lua", true, :lua, %w[ .lua lua ] ),
    Entry.new( :ruby, "Ruby", true, :ruby, %w[ .gemspec .rake .rb .ru Brewfile Gemfile Rakefile config.ru irb pry ruby ] ),
    Entry.new( :erb, "HTML+ERB", true, :erb, %w[ .erb ] ),
    Entry.new( :javascript, "JavaScript", true, :javascript, %w[ .cjs .js .jsx .mjs node ] ),
    Entry.new( :typescript, "TypeScript", true, :javascript, %w[ .ts .tsx ] ),
    Entry.new( :html, "HTML", true, :html, %w[ .htm .html .xhtml ] ),
    Entry.new( :css, "CSS", true, :css, %w[ .css ] ),
    Entry.new( :scss, "SCSS", true, :css, %w[ .sass .scss ] ),
    Entry.new( :shell, "Shell", true, :shell, %w[ .bash .command .sh .zsh .bashrc .bash_aliases .bash_history .bash_login .bash_logout .bash_profile .profile .shinit .shrc .zlogin .zlogout .zprofile .zshenv .zshrc bash dash ksh sh zsh ] ),
    Entry.new( :powershell, "PowerShell", true, :powershell, %w[ .ps1 .psd1 .psm1 ] ),
    Entry.new( :applescript, "AppleScript", true, :applescript, %w[ .applescript .scpt osascript ] ),
    Entry.new( :r, "R", true, :r, %w[ .r .rprofile .Rprofile Rscript ] ),
    Entry.new( :batch, "Batchfile", true, :batch, %w[ .bat .cmd ] ),
    Entry.new( :vim, "Vim Script", true, :vim, %w[ .vim .gvimrc .vimrc ] ),
    Entry.new( :make, "Makefile", true, :make, %w[ .mak .mk GNUmakefile Makefile makefile ] ),
    Entry.new( :docker, "Dockerfile", true, :docker, %w[ .dockerfile Dockerfile ] ),
    Entry.new( :json, "JSON", false, :json, %w[ .json .webmanifest ] ),
    Entry.new( :yaml, "YAML", false, :yaml, %w[ .yaml .yml ] ),
    Entry.new( :toml, "TOML", false, :toml, %w[ .toml Cargo.lock ] ),
    Entry.new( :ini, "INI", false, :ini, %w[ .cfg .conf .ini .editorconfig ] ),
    Entry.new( :gitconfig, "Git Config", false, :ini, %w[ .gitconfig .gitmodules ] ),
    Entry.new( :xml, "XML", false, :xml, %w[ .svg .wflow .xib .xml .xsd .xsl ] ),
    Entry.new( :plist, "XML Property List", false, :plist, %w[ .plist ] ),
    Entry.new( :diff, "Diff", false, :diff, %w[ .diff .patch ] ),
    Entry.new( :markdown, "Markdown", false, :markdown, %w[ .markdown .md ] )
  ].freeze

  BY_NAME = ALL.flat_map { |language| language.names.map { |name| [ name, language ] } }.to_h.freeze

  # by the whole name of a file, by its extension, or by the program its first line asks for; nil for plain text
  def self.of( path, line_first = nil )
    name = File.basename( path )
    BY_NAME[ name ] || BY_NAME[ File.extname( name ).downcase ] || BY_NAME[ line_first.to_s[ /\A#!\s*(?:\S*\/)?(?:env\s+(?:-\S+\s+)*)?([a-z]+)/, 1 ] ]
  end

  def self.find( id )
    ALL.find { |language| language.id == id&.to_sym }
  end
end

#	language.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
