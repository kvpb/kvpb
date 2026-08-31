require "strscan"

# Colors code as GitHub does, by the names GitHub gives its colors (pl-k, pl-s…). A language is a list of rules, tried in order where the reading stands: the first whose pattern fits is colored and stepped over.
# The rules were compared, letter by letter, with GitHub's own pages of these repositories (2026-12-25)
class Syntax
  WORD = /[A-Za-z_]\w*/
  NUMBER = /(?<!\w)(?:0[xX][\h_]+|0[bB][01_]+|\d[\d_]*(?:\.\d+)?(?:[eE][-+]?\d+)?)\w*/
  QUOTED_DOUBLE = /"(?:\\.|[^"\\\n])*"?/m
  QUOTED_SINGLE = /'(?:\\.|[^'\\\n])*'?/m
  COMMENT = %r{//.*|/\*.*?(?:\*/|\z)}m
  COMMENT_LINE = %r{//[^\n]*|/\*.*?(?:\*/|\z)}m
  COMMENT_HASH = /#[^\n]*/
  CALL = /[A-Za-z_]\w*(?=[ \t]*\()/

  # words by their color, turned into the color of each word
  def self.table( colors )
    colors.flat_map { |color, words| words.split.map { |word| [ word, color.to_s ] } }.to_h
  end

  # A rule is a pattern and what it is given: a word, the color of the whole; a list, the color of each of its groups; a table, the color of each word, the rule being left aside for the others; a symbol, another list of rules, used inside; a function, asked with the word and the variables of the text; nil, the color of the text
  RULES = {
    c: [
      [ COMMENT_LINE, "c" ],
      [ /^[ \t]*(#[ \t]*include)[ \t]*(<[^>\n]*>|"[^"\n]*")/, [ "k", "s" ] ],
      [ /^[ \t]*#[ \t]*\w+/, "k" ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ], [ NUMBER, "c1" ],
      [ WORD, table( k: "auto break case const continue default do else enum extern for goto if inline register restrict return sizeof static struct switch typedef union volatile while", c1: "NULL true false" ) ],
      [ CALL, "en" ],
      [ /(?<=\.|->)[a-z_]\w*/, "c1" ],
      [ WORD, nil ],
      [ /[-+*\/%=<>!&|^~?]+/, "c1" ]
    ],
    cpp: [
      [ COMMENT_LINE, "c" ],
      [ /^[ \t]*#[ \t]*(include)[ \t]*(<[^>\n]*>|"[^"\n]*")/, [ "k", "s" ] ],
      [ /^[ \t]*#[ \t]*(\w+)/, [ "k" ] ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ], [ NUMBER, "c1" ],
      [ WORD, table(
        k: "auto bool break case catch char class const constexpr const_cast continue default delete do double dynamic_cast else enum explicit extern float for friend goto if inline int long mutable namespace new noexcept operator private protected public register reinterpret_cast return short signed sizeof static static_cast struct switch template throw try typedef typename union unsigned using virtual void volatile wchar_t while",
        c1: "NULL true false nullptr this int8_t int16_t int32_t int64_t uint8_t uint16_t uint32_t uint64_t size_t ssize_t time_t intptr_t uintptr_t abs acos asin atan atan2 atof atoi atol calloc ceil cos exp fabs floor fmod free log log10 malloc memcpy memset pow printf rand realloc sin sprintf sqrt srand strcmp strcpy strlen strtol system tan time tolower toupper" ) ],
      [ /(?<=[a-z_\d]\s)[A-Za-z_]\w*(?=\([^;\n]*\)\s*(?:\{|\n\s*\{))/, "en" ],
      [ WORD, nil ]
    ],
    rust: [
      [ COMMENT_LINE, "c" ],
      [ /#!?\[[^\]\n]*\]/, "c1" ],
      [ /b?r?"(?:\\.|[^"\\])*"/m, "s" ], [ /b?'(?:\\[^\n]|[^'\\\n])'/, "s" ],
      [ NUMBER, "c1" ],
      [ WORD, table( k: "as async await break const continue crate dyn else enum extern fn for if impl in let loop match mod move mut pub ref return static struct super trait type union unsafe use where while", c1: "true false", smi: "self Self" ) ],
      [ /[A-Za-z_]\w*!/, "en" ],
      [ CALL, "en" ],
      [ /[A-Z]\w*(?=::)/, "v" ],
      [ WORD, nil ],
      [ /[*&]+/, "c1" ]
    ],
    go: [
      [ COMMENT_LINE, "c" ],
      [ /`[^`]*`/m, "s" ], [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ], [ NUMBER, "c1" ],
      [ WORD, table( k: "break case chan const continue default defer else fallthrough for func go goto if import interface map package range return select struct switch type var", c1: "true false nil iota" ) ],
      [ /(?<=\.)[A-Za-z_]\w*/, "c1" ],
      [ WORD, nil ],
      [ /[-+*\/%=<>!&|^:]*[-+*\/%=<>!&|^]/, "c1" ]
    ],
    python: [
      [ COMMENT_HASH, "c" ],
      [ /[rRbBuUfF]{0,2}(?:"""(?:\\.|[^\\])*?"""|'''(?:\\.|[^\\])*?''')/m, "s" ],
      [ /[rRbBuUfF]{0,2}(?:"(?:\\.|[^"\\\n])*"?|'(?:\\.|[^'\\\n])*'?)/m, "s" ],
      [ NUMBER, "c1" ],
      [ /(def|class)([ \t]+)(\w+)/, [ "k", nil, "en" ] ],
      [ /(?<!\.)(?:cdef|cpdef|cimport|ctypedef|nogil|extern|inline)\b/, "k" ],
      [ WORD, table( k: "as assert async await break class continue def del elif else except finally for from global if import lambda nonlocal pass raise return try while with yield", c1: "and in is not or None True False NotImplemented Ellipsis" ) ],
      [ /(?<!\.)(?:str|int|float|bool|list|dict|set|tuple|bytes|object)(?=[ \t]*(?:[,)=\]|:\n]|->))/, nil ],
      [ /(?<=\.)[A-Za-z_]\w*/, "c1" ],
      [ CALL, "en" ],
      [ /@[\w.]+/, "en" ],
      [ /[A-Z][A-Z\d_]+(?!\w)/, "c1" ], [ /[A-Z]\w*/, "v" ],
      [ WORD, nil ],
      [ /->|[-+*\/%=<>!&|^~@]+/, "c1" ]
    ],
    lua: [
      [ /--\[\[.*?(?:\]\]|\z)|--[^\n]*/m, "c" ],
      [ /\[(?<level>=*)\[.*?(?:\]\k<level>\]|\z)/m, "s" ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ],
      [ NUMBER, "c1" ],
      [ /(function)([ \t]+)((?:\w+[.:])*)(\w+)/, [ "k", nil, nil, "en" ] ],
      [ WORD, table( k: "and break do else elseif end for function goto if in local not or repeat return then until while", c1: "true false nil" ) ],
      [ /(?<![\w.])(?:coroutine|debug|io|math|os|package|string|table)\.(?!getn)\w+/, "c1" ],
      [ CALL, "c1" ],
      [ /(?<=[^.]\.)[A-Za-z_]\w*|[A-Za-z_]\w*(?=:\w)/, "en" ],
      [ WORD, nil ],
      [ /\.\.|[-+*\/%=<>~#^]+/, "k" ]
    ],
    applescript: [
      [ /--[^\n]*|#[^\n]*|\(\*.*?(?:\*\)|\z)/m, "c" ],
      [ QUOTED_DOUBLE, "s" ],
      [ NUMBER, "c1" ],
      [ /^([ \t]*)(on|to)([ \t]+)(?!error\b)(\w+)(\(?)([^)\n]*)/, [ nil, "k", nil, "en", nil, "v" ] ],
      [ /^([ \t]*)(end)([ \t]+)(?!(?:considering|if|ignoring|repeat|tell|timeout|transaction|try|using|with)\b)(\w+)/, [ nil, "k", nil, nil ] ],
      [ /\b(?:do shell script|quoted form|ASCII character|POSIX (?:file|path)|path to|volume settings|run script|display (?:alert|dialog|notification)|text item delimiters|current date)\b/, "c1" ],
      [ WORD, table( k: "and as but by considering contain contains continue copy div else end equal equals error every exit from get given global if ignoring in is it its local mod not number of on or prop property put ref reference repeat returning set starts tell than that the then thru through timeout times to transaction try until where while whose with without", c1: "application boolean count date false file integer item items linefeed list me missing my real record return run script space tab text true value" ) ],
      [ WORD, nil ],
      [ /[-+*\/=<>&^≤≥≠÷]+/, "k" ]
    ],
    r: [
      [ COMMENT_HASH, "c" ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ],
      [ NUMBER, "c1" ],
      [ /([A-Za-z.][\w.]*)([ \t]*)(<-|=)([ \t]*)(function)\b/, [ "en", nil, "k", nil, "k" ] ],
      [ /[A-Za-z.][\w.]*(?=[ \t]*=(?!=))/, "v" ],
      [ /\.\.\.|\b(?:break|else|for|function|if|in|next|repeat|return|while)\b(?!\.)/, "k" ],
      [ /\b(?:FALSE|Inf|NA|NULL|NaN|TRUE)\b/, "c1" ],
      [ /[A-Za-z.][\w.]*/, nil ],
      [ /<<?-|->>?|%[^%\n]*%|[-+*\/=<>!&|^~:?]+/, "k" ]
    ],
    javascript: [
      [ %r{/\*\*.*?(?:\*/|\z)}m, :jsdoc ],
      [ COMMENT_LINE, "c" ],
      [ /`(?:\\.|[^`\\])*`?/m, :template ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ],
      [ %r{(?<=[=(,:?&|!\[]|return)([ \t]*)(/(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n*\[])(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n\[])*/[a-z]*)}, [ nil, :regexp ] ],
      [ NUMBER, "c1" ],
      [ /(?<!\.)(?:async|await|break|case|catch|class|const|continue|debugger|default|delete|do|else|export|extends|finally|for|from(?=[ \t]+["'])|function|get(?=[ \t]+\w+[ \t]*\()|if|import|in|instanceof|let|new|of|return|set(?=[ \t]+\w+[ \t]*\()|static|switch|throw|try|typeof|var|void|while|with|yield)(?![\w$])/, "k" ],
      [ /(?<!\.)(?:true|false|null|undefined|NaN|Infinity)(?![\w$])/, "c1" ],
      [ /(?<=[{,\n])([ \t]*)([A-Za-z_$][\w$]*)(?=[ \t]*:)/, [ nil, "c1" ] ],
      [ /(?<=static )[A-Za-z_$][\w$]*(?=[ \t]*=)/, "c1" ],
      [ /(?<=new )[A-Z][\w$]*/, "v" ],
      [ /(?<![\w)\]]\.)(?:this|super|window|document|console|module|exports|require(?!\())(?![\w$])/, nil ],
      [ /[A-Za-z_$][\w$]*(?=[ \t]*(?:\(|=[ \t]*(?:async[ \t]*)?(?:function|\([^()\n]*\)[ \t]*=>|\w+[ \t]*=>)))(?<!new )/, "en" ],
      [ /(?<=\.)[A-Za-z_$][\w$]*/, "c1" ],
      [ /[A-Z][A-Z\d_]+(?![\w$])/, "c1" ],
      [ /[A-Z][\w$]*/, "v" ],
      [ /[A-Za-z_$][\w$]*/, nil ],
      [ /\?\?=?|[-+*\/%=<>!&|^~]+/, "c1" ]
    ],
    jsdoc: [
      [ /(?<![\w.-])@\w+/, "k" ],
      [ /[^@]+|@/, "c" ]
    ],
    template: [
      [ /\$(?<braces>\{(?:[^{}`]|`[^`]*`|\g<braces>)*\})/, :template_code ],
      [ /(?:\\.|\$(?!\{)|[^\\$])+/m, "s" ]
    ],
    template_code: [ [ /\A\$\{|\}\z/, nil ] ],
    regexp: [
      [ /\\./, "sr" ],
      [ /[^\\]+/, "s" ]
    ],
    ruby: [
      [ /^=begin\b.*?(?:^=end\b|\z)/m, "c" ],
      [ /^__END__$.*/m, "c" ],
      [ COMMENT_HASH, "c" ],
      [ /<<[-~]?(["'`]?)([A-Z_]+)\1[^\n]*\n.*?^[ \t]*\2(?!\w)/m, "s" ],
      [ /(?<string>"(?:\\.|#(?<code>\{(?:[^{}"']|'(?:\\.|[^'\\])*'|\g<string>|\g<code>)*\})|[^"\\])*"?)/m, :interpolated ],
      [ /'(?:\\.|[^'\\])*'?/m, "s" ], [ /`(?:\\.|[^`\\])*`/m, "s" ],
      [ /%[wWiI]\[[^\]]*\]|%[wWiI]\([^)]*\)/m, "s" ], [ /%[qQ]?\{[^{}]*\}|%[qQ]?\([^()]*\)/m, "s" ],
      [ /%r\{(?:\\.|\{[^{}]*\}|[^{}\\])*\}[a-z]*/m, :regexp ],
      [ %r{(?<=[=(,\[\{|&!?]|\bif|\bunless|\bwhen|\band|\bor|\bin|\bmatch\?|\bgsub|\bscan)([ \t]*)(/(?:\\.|[^/\\\n])+/[a-z]*)}, [ nil, :regexp ] ],
      [ /(?<![:\w]):(?:[A-Za-z_]\w*[?!=]?|"(?:\\.|[^"\\])*"|[-+*\/%<=>\[\]!~]+)/, "s" ],
      [ /(?<![\w:?.])([A-Za-z_]\w*[?!]?)(:)(?!:)(?=\s|$)/, [ "s", nil ] ],
      [ NUMBER, "c1" ],
      [ /(def)([ \t]+)(self)(\.)([A-Za-z_]\w*[?!=]?)/, [ "k", nil, nil, nil, "en" ] ],
      [ /(def)([ \t]+)([A-Za-z_]\w*[?!]?|[-+*\/%<=>\[\]!~]+)/, [ "k", nil, "en" ] ],
      [ /(class|module)([ \t]+)([A-Z]\w*(?:::[A-Z]\w*)*)/, [ "k", nil, "v" ] ],
      [ /(?<![.\w])(?:alias|and|begin|BEGIN|break|case|class|def|do|else|elsif|end|END|ensure|for|if|in|module|next|not|or|redo|rescue|retry|return|then|undef|unless|until|when|while|yield|defined\?|include|extend|private|protected|public|raise|require|require_relative)(?![\w?!:])/, "k" ],
      [ /(?<![.\w])(?:nil|true|false|self|super|__FILE__|__dir__|__LINE__|__method__)(?![\w?!:])/, "c1" ],
      [ /@@?[A-Za-z_]\w*/, "c1" ], [ /\$\w+|\$./, nil ],
      [ /[A-Z][A-Z\d_]+(?!\w)/, "c1" ],
      [ /[A-Z]\w*/, "v" ],
      [ /(?<=\.)[a-z_]\w*[?!]?/, "en" ],
      [ /[a-z_]\w*(?:[?!](?!=))?/, ->( name, variables ) { "en" unless variables.include?( name ) } ],
      [ /(?<![=!<>])=(?![=~>])|[-+*\/|&]{1,2}=(?!=)/, "c1" ],
      [ /[-+*\/%=<>!&|^~?]+/, nil ]
    ],
    interpolated: [
      [ /#(?<code>\{(?:[^{}"]|"(?:\\.|[^"\\])*"|\g<code>)*\})/m, :interpolation ],
      [ /(?:\\.|#(?!\{)|[^\\#])+/m, "s" ]
    ],
    interpolation: [
      [ /\A#\{|\}\z/, nil ]
    ],
    erb: [
      [ /<%#.*?(?:%>|\z)/m, "c" ],
      [ /(<%[=-]?)(.*?)(-?%>)/m, [ "k", :ruby, "k" ] ]
    ],
    html: [
      [ /<!--.*?(?:-->|\z)/m, "c" ],
      [ /<!DOCTYPE[^>]*>/i, "c1" ],
      [ /(<script\b[^>]*>)(.*?)(<\/script>)/mi, [ :tag, :javascript, :tag ] ],
      [ /(<style\b[^>]*>)(.*?)(<\/style>)/mi, [ :tag, :css, :tag ] ],
      [ /<\/?[A-Za-z](?:"[^"]*"|'[^']*'|[^>"'])*>?/m, :tag ],
      [ /&#?\w+;/, "c1" ]
    ],
    tag: [
      [ /(<\/?)([\w:-]+)/, [ nil, "ent" ] ],
      [ /(=\s*)(["'])((?:<%.*?%>|(?!\2).)*)(\2)/m, [ "c1", nil, :attribute, nil ] ],
      [ /(=\s*)([^\s>"']+)/, [ "c1", "s" ] ],
      [ /[^\s=>\/"']+/, "c1" ]
    ],
    attribute: [
      [ /(?:(?!<%).)+/m, "s" ]
    ],
    css: [
      [ /\/\*.*?(?:\*\/|\z)/m, "c" ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ],
      [ /@[\w-]+/, "k" ], [ /!important/, "k" ],
      [ /#\h{3,8}(?=[\s;,)])/, "s" ],
      [ /--[\w-]+(?=[ \t]*:)/, "c1" ], [ /--[\w-]+/, nil ],
      [ /(?<=[{;]|\*\/)(\s*)([a-z-]+)(?=[ \t]*:[^{]*[;}])/, [ nil, "c1" ] ],
      [ /-?\d*\.?\d+(?:%|[a-z]+)?/, "c1" ],
      [ /([.#])([A-Za-z_][\w-]*)(?=[^;{}]*\{)/, [ nil, "c1" ] ],
      [ /(:{1,2})([a-z-]+)(?=[^;{}]*\{)/, [ nil, "c1" ] ],
      [ /(\[\s*)([\w-]+)(\s*[~^$*|]?=)?/, [ nil, "c1", "c1" ] ],
      [ /(?<=:)not(?=\()/, "c1" ], [ /(?<![\w-])[a-z][\w-]*(?=\()/, "en" ],
      [ /(?<=\s)[-+*\/](?=\s)/, "c1" ],
      [ /(?<![\w-])[a-z][a-z\d]*(?![\w-])(?=[^;{}]*\{)/, "ent" ],
      [ /[A-Za-z_-][\w-]*/, nil ],
      [ /[>+~*](?=[^;{}]*\{)/, "c1" ]
    ],
    shell: [
      [ /(?<![\w$\\{])#[^\n]*/, "c" ],
      [ /<<-?\s*(["']?)(\w+)\1[^\n]*\n.*?^\t*\2$/m, "s" ],
      [ /\$'(?:\\.|[^'\\])*'?/m, "s" ], [ /'[^']*'?/m, "s" ],
      [ /(?<quoted>"(?:\\.|\$\((?<code>(?:[^()"\\]|\\.|\g<quoted>|\(\g<code>\))*)\)|[^"\\])*"?)/m, :shell_quoted ],
      [ /(?<substitution>\$\((?<inside>(?:[^()"'\\]|\\.|"(?:\\.|\g<substitution>|[^"\\])*"|'[^']*'|\(\g<inside>\))*)\))/m, :shell_quoted ],
      [ /(?<=[\s\]])\*(?=[ \t]*\))/, "k" ],
      [ /\$(?:\w+|[#?@*!$-])/, nil ], [ /\$\{[^}]*\}/, nil ],
      [ /(function)([ \t]+)([\w-]+)/, [ "k", nil, "en" ] ],
      [ /([\w-]+)(?=[ \t]*\(\))/, "en" ],
      [ /(?<![\w.\/-])(?:if|then|else|elif|fi|for|while|until|do|done|case|esac|in|select|function|declare|typeset|local|export|readonly|return|break|continue)(?![\w.\/=-])/, "k" ],
      [ /(?<![\w.\/-])(?:alias|bg|bind|builtin|cd|command|compgen|complete|dirs|echo|eval|exec|exit|false|fg|getopts|hash|help|history|jobs|kill|let|logout|popd|printf|pushd|pwd|read|set|shift|shopt|source|suspend|test|times|trap|true|type|ulimit|umask|unalias|unset|wait)(?![\w.\/=-])/, "c1" ],
      [ /(?<=\s)-(?:eq|ne|lt|le|gt|ge|[a-z])(?=\s[^\n]*\])/, "k" ],
      [ /&&|\|\|?|;;?|\d?>&?\d?|<|&/, "k" ],
      [ /[\w.\/-]+/, nil ]
    ],
    shell_quoted: [
      [ /\$\{[^}]*\}|\$\w+|\$[#?@*!$-]/, nil ],
      [ /(?:\\.|\$(?![\w{#?@*!$-])|[^\\$])+/m, "s" ]
    ],
    batch: [
      [ /^[ \t]*(?:@?rem\b|::)[^\n]*/i, "c" ],
      [ /(set[ \t]+)(")(\w+)(=)([^"\n]*"?)/i, [ "k", "s", nil, "k", :batch_quoted ] ],
      [ /(echo)(?![ \t]+(?:on|off)\b)([^%<>&|"\n]*)/i, [ "k", nil ] ],
      [ /"[^"\n]*"?/, :batch_quoted ],
      [ /%~\w+|%%~?\w/, "v" ], [ /%\w+%|!\w+!/, nil ],
      [ /(^[ \t]*:)(\w+)/, [ nil, "k" ] ],
      [ /(goto[ \t]+:?|call[ \t]+:)(\w+)/i, [ "k", "k" ] ],
      [ /(?<![\w\\.\/:-])(?:assoc|attrib|call|cd|cls|copy|del|dir|do|echo|else|endlocal|enableextensions|enabledelayedexpansion|errorlevel|exist|defined|exit|for|if|in|mkdir|md|move|not|off|on|pause|popd|pushd|rd|ren|rmdir|set|setlocal|shift|start|title|type|equ|neq|lss|leq|gtr|geq)(?![\w\\.\/:-])/i, "k" ],
      [ /(?<!\w)(?:nul|con|prn|aux)(?!\w)/i, "c1" ],
      [ /(?<![\w.\\])\d+(?![\w.\\])/, "c1" ],
      [ /[@=]|[<>]+&?|&&?|\|\|?/, "k" ],
      [ /[\w.\\\/:-]+/, nil ]
    ],
    batch_quoted: [
      [ /%~\w+|%%~?\w/, "v" ], [ /%\w+%|!\w+!/, nil ],
      [ /[^%!]+|[%!]/, "s" ]
    ],
    powershell: [
      [ /<#.*?(?:#>|\z)/m, "c" ], [ COMMENT_HASH, "c" ],
      [ /@'\r?\n.*?^'@/m, "s" ], [ /@"\r?\n.*?^"@/m, "s" ],
      [ /"(?:`.|""|[^"`])*"?/m, :powershell_quoted ], [ /'(?:''|[^'])*'?/m, "s" ],
      [ /(?<!\w)\$(?:true|false|null|_)(?!\w)|\$ErrorActionPreference/i, "c1" ],
      [ /(\$)(script|global|local|private|using)(:\w+)/i, [ nil, "k", nil ] ],
      [ /\$(?:\w+:)?\w+/, nil ],
      [ /(function|filter)([ \t]+)([\w-]+)/i, [ "k", nil, "en" ] ],
      [ /(?<![\w.$-])(?:begin|break|catch|class|continue|data|do|else|elseif|end|enum|exit|filter|finally|for|foreach|from|function|if|in|param|process|return|switch|throw|trap|try|until|using|while)(?![\w-])/i, "k" ],
      [ /(?<=\s)-(?:not|and|or|eq|ne|gt|ge|lt|le|like|notlike|match|notmatch|as|is|isnot|in|notin|contains|replace|split|join|f)(?!\w)/i, "k" ],
      [ /(?<![\w.$])[A-Z][A-Za-z]+-[A-Z]\w+/, "c1" ],
      [ /(-)([A-Za-z]\w*)/, [ "k", nil ] ],
      [ NUMBER, "c1" ],
      [ /(?<=\[)([A-Za-z][\w.]*)(?=[\[\]])/, [ "k" ] ],
      [ /[\w.]+/, nil ],
      [ /[=|,+*\/%!@-]+/, "k" ]
    ],
    powershell_quoted: [
      [ /\$(?:\w+:)?\w+/, nil ],
      [ /(?:`.|[^$`]|\$)+?(?=\$\w|\z)/m, "s" ]
    ],
    vim: [
      [ /^[ \t]*"[^\n]*/, "c" ], [ /(?<=[ \t])"[^"\n]*$/, "c" ],
      [ /"(?:\\.|[^"\\\n])*"/, "s" ], [ /'(?:''|[^'\n])*'/, "s" ],
      [ /(function!?)([ \t]+)((?:[abglstvw]:)?)([\w#]+)/, [ "k", nil, "k", "en" ] ],
      [ /([abglstvw]:)(\w+)(?=\()/, [ "k", "en" ] ],
      [ /([abglstvw]:)(\w+)/, [ "k", nil ] ],
      [ /^[ \t]*(hi|highlight)(!?)([ \t]+(?:def(?:ault)?[ \t]+)?link[ \t]+)(\w+)([ \t]+)(\w+)/, [ "c1", "k", "c1", "v", nil, "v" ] ],
      [ /(?<![\w:])(?:if|else|elseif|endif|for|endfor|while|endwhile|function|endfunction|return|let|unlet|try|catch|finally|endtry|syntax|au|autocmd|augroup|in|is|isnot)(?!\w)!?/, "k" ],
      [ /(?<![\w:])(?:call|hi|highlight|set|setlocal|echo|echom|echoerr|execute|exe|command|map|nmap|vmap|imap|noremap|nnoremap|vnoremap|inoremap|source|runtime|filetype|colorscheme|finish|silent|clear|link|match|region|keyword)(?!\w)/, "c1" ],
      [ /[a-z]\w*(?=\()/, "en" ],
      [ /&\w+/, nil ],
      [ NUMBER, "c1" ],
      [ WORD, nil ],
      [ /[-+*\/%=<>!&|~?#]+/, "k" ]
    ],
    json: [
      [ COMMENT_LINE, "c" ],
      [ /("(?:\\.|[^"\\\n])*")(?=\s*:)/, "ent" ],
      [ QUOTED_DOUBLE, "s" ],
      [ /-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?/, "c1" ],
      [ /true|false|null/, "c1" ]
    ],
    toml: [
      [ COMMENT_HASH, "c" ],
      [ /"""(?:\\.|[^\\])*?"""|'''.*?'''/m, "s" ], [ QUOTED_DOUBLE, "s" ], [ /'[^'\n]*'/, "s" ],
      [ /(^[ \t]*\[{1,2})([^\]\n]+)/, [ nil, :toml_table ] ],
      [ /^[ \t]*[\w.-]+(?=[ \t]*=)/, nil ],
      [ /(?<![\w.])(?:true|false|inf|nan|[-+]?\d[\w.:-]*)/, "c1" ]
    ],
    toml_table: [
      [ /[^.]+/, "en" ],
      [ /\./, nil ]
    ],
    ini: [
      [ /^[ \t]*[;#][^\n]*/, "c" ],
      [ /^[ \t]*\[[^\]\n]*\]/, "en" ],
      [ /^[ \t]*([\w.\\ -]+?)(?=[ \t]*[=:])/, [ "k" ] ],
      [ QUOTED_DOUBLE, "s" ], [ /'[^'\n]*'/, "s" ],
      [ /[^\n"']+/, nil ]
    ],
    make: [
      [ /(?<![\\$])#[^\n]*/, "c" ],
      [ /^\.[A-Z_]+/, "c1" ],
      [ /^(?:-?include|sinclude|ifeq|ifneq|ifdef|ifndef|else|endif|define|endef|export|unexport|override|vpath)(?!\w)/, "k" ],
      [ /^([\w.-]+)(?=[ \t]*[?+]?=)/, nil ],
      [ /^(?:[^\s:=#$]|\$\([^)\n]*\))(?:[^:=#\n$]|\$\([^)\n]*\))*?(?=[ \t]*::?(?!=))/, :make_target ],
      [ /\$[@<^?*%+|]/, "c1" ],
      [ /(?<reference>\$\((?:[^()\n]|\g<reference>)*\))/, :make_reference ],
      [ /\$\{?\w+\}?/, nil ],
      [ /(?<=[\s\/])%/, "c1" ]
    ],
    make_target: [
      [ /\$\([^)\n]*\)/, :make_reference ],
      [ /%/, "c1" ],
      [ /[^$%]+|\$/, "en" ]
    ],
    make_reference: [
      [ /(\A\$\()(wildcard|patsubst|subst|shell|filter|filter-out|sort|word|words|firstword|lastword|dir|notdir|suffix|basename|addsuffix|addprefix|join|foreach|if|call|eval|origin|error|warning|info|strip|findstring)(?!\w)/, [ "s", "c1" ] ],
      [ /\A\$\(|\)\z/, "s" ],
      [ /(?<reference>\$\((?:[^()\n]|\g<reference>)*\))/, :make_reference ]
    ],
    docker: [
      [ /^[ \t]*#[^\n]*/, "c" ],
      [ /^[ \t]*(?:ADD|ARG|CMD|COPY|ENTRYPOINT|ENV|EXPOSE|FROM|HEALTHCHECK|LABEL|MAINTAINER|ONBUILD|RUN|SHELL|STOPSIGNAL|USER|VOLUME|WORKDIR)(?!\w)/, "k" ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ]
    ],
    yaml: [
      [ /(?<![^\s])#[^\n]*/, "c" ],
      [ /-(?=[ \t])/, nil ],
      [ /("[^"\n]*"|'[^'\n]*'|[^\s#:,{}\[\]"'][^\n:#]*?)(?=[ \t]*:(?:\s|$))/, "ent" ],
      [ /:(?=\s|$)/, nil ],
      [ /[&*][\w-]+/, nil ],
      [ /([|>][-+\d]*[ \t]*\n)((?:(?<spaces>[ \t]+)[^\n]*\n?|\n)+?)(?=^[ \t]*[\w"'-]+[^\n]*:(?:\s|$)|^[ \t]*-[ \t]|\z)/, [ "k", "s" ] ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ],
      [ /(?<=[ \t])(?:true|false|null|yes|no|on|off|~|-?\d+(?:\.\d+)?)(?=[ \t]*(?:$|#))/i, "c1" ],
      [ /[^\s][^\n#]*?(?=[ \t]*(?:$|[ \t]#))/, "s" ]
    ],
    plist: [
      [ /(<key>)([^<]*)(<\/key>)/, [ :xml_tag, "c1", :xml_tag ] ],
      [ /(<(?:integer|real|data|date)>)([^<]*)(<\/(?:integer|real|data|date)>)/, [ :xml_tag, "c1", :xml_tag ] ],
      [ /(<string>)([^<]*)(<\/string>)/, [ :xml_tag, "s", :xml_tag ] ]
    ],
    xml: [
      [ /<!--.*?(?:-->|\z)/m, "c" ],
      [ /<!\[CDATA\[.*?(?:\]\]>|\z)/m, "s" ],
      [ /<[^>]*>/m, :xml_tag ]
    ],
    xml_tag: [
      [ /(<[\/?!]?)([\w:.-]+)/, [ nil, "ent" ] ],
      [ QUOTED_DOUBLE, "s" ], [ QUOTED_SINGLE, "s" ],
      [ /[\w:.-]+/, "e" ]
    ],
    markdown: [
      [ /^(`{3,}|~{3,})([^\n]*)(\n.*?)(?:^(\1[ \t]*)$|\z)/m, [ "s", "en", nil, "s" ] ],
      [ /^\#{1,6}[ \t][^\n]*/, "mh" ], [ /^[^\n]+\n(?:=+|-{3,})[ \t]*$/, "mh" ],
      [ /<!--.*?(?:-->|\z)/m, "c" ],
      [ /<\/?[A-Za-z][^>\n]*>/, :xml_tag ],
      [ /(^[ \t]*)([-*+]|\d+\.)(?=[ \t])/, [ nil, "v" ] ],
      [ /(`+)([^`\n]+)(\1)/, [ "s", "c1", "s" ] ], [ /(&)([a-z]+)(;)/, [ "c1", "k", "c1" ] ],
      [ /\*\*[^*\n]+\*\*|__[^_\n]+__/, "mb" ], [ /(?<![\w*])\*[^*\s][^*\n]*\*|(?<!\w)_[^_\s][^_\n]*_(?!\w)/, "mi" ],
      [ /(!?\[)([^\]\n]*)(\]\()([^)\n]*)(\))/, [ "s", nil, "s", "corl", "s" ] ],
      [ /^>[^\n]*/, "ent" ],
      [ /[\w]+/, nil ]
    ],
    diff: [
      [ /^(?:diff|index|new file|deleted file|similarity|rename|old mode|new mode|---|\+\+\+)[^\n]*/, "c1" ],
      [ /^@@[^\n]*?@@/, "mdr" ],
      [ /^\+[^\n]*/, "mi1" ], [ /^-[^\n]*/, "md" ],
      [ /^ [^\n]*/, nil ]
    ]
  }

  # the languages whose code is also read inside another's
  RULES[ :erb ] += RULES[ :html ]
  RULES[ :plist ] += RULES[ :xml ]
  RULES[ :tag ].unshift( *RULES[ :erb ].first( 2 ) )
  RULES[ :attribute ].unshift( *RULES[ :erb ].first( 2 ) )
  RULES[ :template_code ].concat( RULES[ :javascript ] )
  RULES[ :interpolation ].concat( RULES[ :ruby ] )
  RULES.each_value( &:freeze )
  RULES.freeze

  def self.lines( text, language )
    new.lines( text, language )
  end

  # the lines of a text, in HTML
  def lines( text, language )
    @lines = [ +"" ]
    @variables = variables( text )
    read( text, language )
    @lines.map( &:html_safe )
  end

  private
    # the names a text in Ruby gives a value to, or takes one by: any other name is a call
    def variables( text )
      assigned = text.scan( /(?<![.@$\w])([a-z_]\w*)(?=(?:,[ \t]*\*?[a-z_]\w*)*[ \t]*(?:[-+*\/|&]{0,2}=(?![=~>])|=>[ \t]*$))/ )
      taken = text.scan( /\|([^|\n]{1,120})\||def[ \t]+[\w.?!=]+[ \t]*\(([^)\n]*)\)|->\(([^)\n]*)\)|rescue[^\n]*=>([^\n]*)|for([^\n]*)[ \t]in[ \t]/ )
      ( assigned.flatten + taken.flatten.compact.flat_map { |names| names.scan( /(?<![\w.@:"'])[a-z_]\w*/ ) } ).to_set
    end

    def read( text, language )
      rules = RULES[ language ]
      return write( text, nil ) unless rules

      scanner = StringScanner.new( text, fixed_anchor: true )
      plain = +""

      until scanner.eos?
        rule = rules.find { |pattern, color| scanner.match?( pattern )&.positive? && !( color.is_a?( Hash ) && !color.key?( scanner.matched ) ) }
        if rule.nil?
          plain << scanner.getch
          next
        end

        write( plain, nil )
        plain = +""
        color = rule.last
        matched = scanner.matched
        case color
        when Array then write_groups( scanner, matched, color )
        when Hash then write( matched, color[ matched ] )
        when Symbol then read( matched, color )
        when Proc then write( matched, color.call( matched, @variables ) )
        else write( matched, color )
        end
        scanner.pos += matched.bytesize
      end
      write( plain, nil )
    end

    # each group in its color, and what is between them in the color of the text
    def write_groups( scanner, matched, colors )
      rest = matched
      colors.each_with_index do |color, index|
        group = scanner[ index + 1 ]
        next if group.blank? && group != " "

        before, group, rest = rest.partition( group )
        write( before, nil )
        color.is_a?( Symbol ) ? read( group, color ) : write( group, color )
      end
      write( rest, nil )
    end

    # a color ends with its line, and starts again on the next
    def write( text, color )
      return if text.empty?

      text.split( "\n", -1 ).each_with_index do |line, index|
        @lines << +"" if index.positive?
        next if line.empty?

        @lines.last << ( color.nil? || color == "smi" ? ERB::Util.html_escape( line ) : %(<span class="pl-#{ color }">#{ ERB::Util.html_escape( line ) }</span>) )
      end
    end
end

#	syntax.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
