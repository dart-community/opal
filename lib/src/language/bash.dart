import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';

/// Lexical highlighting for Bash and compatible Unix shells,
/// including POSIX `sh` and Zsh.
@internal
final class BashGrammar extends MatcherGrammar {
  const BashGrammar();

  static const Tag _builtInCommand = Tag('built-in', parent: Tags.function);
  static const Tag _singleQuoteBegin = Tag(
    'begin',
    parent: Tags.singleQuoteString,
  );
  static const Tag _singleQuoteEnd = Tag('end', parent: Tags.singleQuoteString);
  static const Tag _doubleQuoteBegin = Tag(
    'begin',
    parent: Tags.doubleQuoteString,
  );
  static const Tag _doubleQuoteEnd = Tag('end', parent: Tags.doubleQuoteString);
  static const Tag _interpolationBegin = Tag(
    'begin',
    parent: Tags.stringInterpolation,
  );
  static const Tag _interpolationEnd = Tag(
    'end',
    parent: Tags.stringInterpolation,
  );

  /// Lookbehind for the start of a standalone shell word.
  static const String _wordStart = r'(?<!\S)';

  /// Lookahead for the end of a standalone shell word.
  static const String _wordEnd = r'(?=[\s;|&)<>]|$)';

  static const String _identifierPattern = r'[a-zA-Z_][a-zA-Z0-9_]*';
  static const String _commandNamePattern =
      r'[a-zA-Z0-9_./:+@~][a-zA-Z0-9_./:+@~-]*';
  static const String _longFlag = r'--[a-zA-Z0-9][a-zA-Z0-9_-]*';

  /// The name in a `${...}` expansion, such as `name`, `1`, or `@`.
  static const String _parameterName =
      '(?:$_identifierPattern|[0-9]+|[@*#?\$!-])';

  /// The `))` that closes arithmetic, which also gives way before
  /// an unmatched `)` so an unclosed `((` inside `$(...)` doesn't
  /// swallow the closing `)` of the enclosing substitution.
  static const String _arithmeticEnd = r'\)\)|(?=\))';

  @override
  List<Matcher> get matchers => [_casePattern, _statements];

  /// A `case` pattern at the start of a line, such as `start|restart)`,
  /// which stays plain text instead of reading as a command name.
  ///
  /// Only the top level tries this, since a `)` inside `$(...)` or
  /// a subshell more likely closes it, such as after a final `done`.
  static final Matcher _casePattern = Matcher.regex(
    r'''(?<=^[ \t]*)[^\s#()"'`$;&<>][^()"'`$;&<>]*(?=\))''',
    tag: Tags.unquotedString,
  );

  /// Comments start at `#` only at word start so mid-word `#`, `$#`,
  /// `${#arr[@]}`, `$(pwd)#anchor`, and URL fragments stay text.
  static final Matcher _comment = Matcher.regex(
    r'(?<![^\s;|&(])#.*',
    tag: Tags.lineComment,
  );

  static final Matcher _escape = Matcher.regex(
    r'\\(?:.|$)',
    tag: Tags.stringEscape,
  );

  static final Matcher _standaloneNumber = Matcher.options([
    Matcher.regex('[0-9]+\\.[0-9]+$_wordEnd', tag: Tags.floatLiteral),
    Matcher.regex('[0-9]+$_wordEnd', tag: Tags.integerLiteral),
  ]);

  static final Matcher _assignmentBoolean = Matcher.options([
    Matcher.regex('(?<==)true$_wordEnd', tag: Tags.trueLiteral),
    Matcher.regex('(?<==)false$_wordEnd', tag: Tags.falseLiteral),
  ]);

  /// Quoted strings: `$'...'` ANSI-C strings, `'...'` single-quoted strings,
  /// and `"..."` / `$"..."` double-quoted strings.
  static final Matcher _strings = Matcher.options([
    _ansiCString,
    _singleQuotedString,
    _doubleQuotedString,
  ]);

  static final Matcher _ansiCString = Matcher.wrapped(
    begin: Matcher.verbatim(r"$'", tag: _singleQuoteBegin),
    end: Matcher.verbatim("'", tag: _singleQuoteEnd),
    content: Matcher.options([
      _escape,
      Matcher.regex(r"[^'\\]+", tag: Tags.stringContent),
    ]),
    tag: Tags.singleQuoteString,
  );

  /// Single-quoted strings are completely literal in shell,
  /// with no backslash escaping.
  static final Matcher _singleQuotedString = Matcher.wrapped(
    begin: Matcher.verbatim("'", tag: _singleQuoteBegin),
    end: Matcher.verbatim("'", tag: _singleQuoteEnd),
    content: Matcher.regex(r"[^']+", tag: Tags.stringContent),
    tag: Tags.singleQuoteString,
  );

  static final Matcher _doubleQuotedString = Matcher.wrapped(
    begin: Matcher.regex(r'\$?"', tag: _doubleQuoteBegin),
    end: Matcher.verbatim('"', tag: _doubleQuoteEnd),
    content: Matcher.options([
      Matcher.regex(r'\\(?:[$`"\\]|$)', tag: Tags.stringEscape),
      _expansions,
      // Non-special backslash sequences, such as `\n` in `printf "%s\n"`,
      // remain literal text inside the same string content token.
      Matcher.regex(r'(?:[^"\\$`]|\\[^$`"\\])+', tag: Tags.stringContent),
      _loneStringCharacter,
    ]),
    tag: Tags.doubleQuoteString,
  );

  /// A `$`, `` ` ``, or `\` in string content that didn't start
  /// an expansion or escape.
  static final Matcher _loneStringCharacter = Matcher.regex(
    r'[$`\\]',
    tag: Tags.stringContent,
  );

  /// Shell expansions ordered from longest `$` form to shortest.
  static final Matcher _expansions = Matcher.options([
    _arithmeticExpansion,
    _commandSubstitution,
    _parameterExpansion,
    _backtickSubstitution,
    _simpleVariable,
  ]);

  /// Quoted strings, expansions, and escapes shared across shell word contexts.
  static final Matcher _wordAtoms = Matcher.options([
    _strings,
    _expansions,
    _escape,
  ]);

  /// Plain unquoted text, or any single character no other rule took,
  /// such as a lone `$`, since each context tries its end first.
  static final Matcher _unquotedFallback = Matcher.regex(
    r'''[^\s;|&()<>"'$`\\]+|\S''',
    tag: Tags.unquotedString,
  );

  static final Matcher _arithmeticExpansion = Matcher.wrapped(
    begin: Matcher.verbatim(r'$((', tag: _interpolationBegin),
    end: Matcher.regex(_arithmeticEnd, tag: _interpolationEnd),
    content: Matcher.include(() => _arithmeticContent),
    literal: false,
    tag: Tags.stringInterpolation,
  );

  static final Matcher _commandSubstitution = Matcher.wrapped(
    begin: Matcher.verbatim(r'$(', tag: _interpolationBegin),
    end: Matcher.verbatim(')', tag: _interpolationEnd),
    content: Matcher.include(() => _statements),
    literal: false,
    tag: Tags.stringInterpolation,
  );

  static final Matcher _parameterExpansion = Matcher.wrapped(
    begin: Matcher.verbatim(r'${', tag: _interpolationBegin),
    end: Matcher.regex(r'\}|$', tag: _interpolationEnd),
    content: Matcher.options([
      // A length (`${#var}`) or indirection (`${!var}`) prefix.
      Matcher.regex(r'(?<=\$\{)[#!](?=[a-zA-Z_@*])', tag: Tags.operator),
      Matcher.regex('(?<=\\\$\\{[#!]?)$_parameterName', tag: Tags.variable),
      // An operator only directly follows the name, so characters like
      // `-`, `:`, and `/` in its value or pattern stay literal.
      Matcher.regex(
        '(?<=\\\$\\{[#!]?$_parameterName)'
        r'(?::?[-=?+]|##?|%%?|//?|\^\^?|,,?)',
        tag: Tags.operator,
      ),
      // Quotes in the value or pattern stay literal text so an apostrophe,
      // such as in `"${name:-don't}"`, or an unclosed quote
      // never opens a string.
      Matcher.include(() => _expansions),
      _escape,
      Matcher.regex(r'[^}$`\\]+', tag: Tags.stringContent),
      _loneStringCharacter,
    ]),
    tag: Tags.stringInterpolation,
  );

  /// Legacy backtick command substitution stays on one line,
  /// highlighting only its command name and variables.
  ///
  /// It can't reuse the statement rules, since those would read
  /// the closing `` ` `` as the start of a nested substitution.
  static final Matcher _backtickSubstitution = Matcher.wrapped(
    begin: Matcher.verbatim('`', tag: _interpolationBegin),
    end: Matcher.regex(r'`|$', tag: _interpolationEnd),
    content: Matcher.options([
      Matcher.regex('(?<=`)$_commandNamePattern', tag: Tags.function),
      Matcher.regex(r'\\[$`"\\]', tag: Tags.stringEscape),
      _simpleVariable,
      Matcher.regex(r'[^`$\\]+', tag: Tags.stringContent),
      _loneStringCharacter,
    ]),
    tag: Tags.stringInterpolation,
  );

  static final Matcher _simpleVariable = Matcher.regex(
    '\\\$(?:$_identifierPattern|[0-9@*#?\$!-])',
    tag: Tags.variable,
  );

  static final Matcher _arithmeticContent = Matcher.options([
    // Balance nested `(...)` so an inner `)` doesn't close `))` early.
    // Counting nested parentheses instead of recursing into them
    // keeps long runs of unclosed `(` from overflowing the stack.
    Matcher.wrapped(
      begin: Matcher.verbatim('(', tag: Tags.punctuation),
      end: Matcher.verbatim(')', tag: Tags.punctuation),
      nestable: true,
      content: Matcher.include(() => _arithmeticContent),
      literal: false,
    ),
    _strings,
    _expansions,
    Matcher.regex(
      r'\b(?:0[xX][0-9a-fA-F]+|[0-9]+)\b',
      tag: Tags.integerLiteral,
    ),
    Matcher.regex(_identifierPattern, tag: Tags.variable),
    Matcher.regex(r'[-+*/%<>=!&|^~?:]+', tag: Tags.operator),
    Matcher.verbatim(',', tag: Tags.separator),
    Matcher.regex(r'[;\[\]]', tag: Tags.punctuation),
    Matcher.regex(r'[^\s)]', tag: Tags.unquotedString),
  ]);

  /// A redirection, such as `>`, `2>&1`, `&>>`, `<<<`, or a here-document.
  static final Matcher _redirection = Matcher.options([
    // Here-documents come first,
    // since a plain redirection would otherwise take their `<<`.
    _heredoc,
    Matcher.regex(
      r'(?:&|[0-9]+)?(?:<<<|<<-?|>>|>\||[<>])(?:&[0-9-]*)?',
      tag: Tags.operator,
    ),
  ]);

  /// A here-document, such as `<<EOF`, `<<-'EOF'`, or `<<\EOF`,
  /// whose body runs until a line holding only its delimiter.
  static final Matcher _heredoc = Matcher.select(
    r"""[0-9]*<<-?[ \t]*(\\?(['"]?)([A-Za-z_][\w.-]*)\2)""",
    (match) => Matcher.wrapped(
      // The rest of the opening line, such as `| grep foo` or `> out.txt`,
      // highlights as statements before the body starts on the next line.
      begin: Matcher.wrapped(
        begin: Matcher.regex('[0-9]*<<-?', tag: Tags.operator),
        end: Matcher.regex(r'$'),
        content: Matcher.options([
          // Only the word right after the operator is the delimiter,
          // so a later word that starts with it, such as `EOF.txt`,
          // stays an ordinary word.
          Matcher.regex(
            '(?<=<<-?[ \\t]*)${RegExp.escape(match[1]!)}',
            tag: Tags.label,
          ),
          _statements,
        ]),
        literal: false,
      ),
      // Leading tabs are allowed so `<<-` bodies close as well.
      end: Matcher.regex(
        '^\\t*${RegExp.escape(match[3]!)}\$',
        tag: Tags.label,
      ),
      // A quoted or escaped delimiter keeps the body literal.
      content: match[1] == match[3]
          ? _interpolatedHeredocContent
          : Matcher.regex(r'[\s\S]+', tag: Tags.stringContent),
    ),
  );

  /// Unquoted heredocs expand variables and command substitutions while
  /// keeping quotes and apostrophes literal.
  static final Matcher _interpolatedHeredocContent = Matcher.options([
    Matcher.regex(r'\\(?:[$`\\]|$)', tag: Tags.stringEscape),
    _expansions,
    Matcher.regex(r'(?:[^\\$`]|\\[^$`\\])+', tag: Tags.stringContent),
    _loneStringCharacter,
  ]);

  /// Option flags such as `--port=3000`, `--verbose`, `-euo`, and `--`.
  static final Matcher _flags = Matcher.options([
    Matcher.capture(
      '$_wordStart($_longFlag)(=)',
      captures: const [Tags.modifierKeyword, Tags.operator],
    ),
    Matcher.regex(
      '$_wordStart(?:$_longFlag|-[a-zA-Z][a-zA-Z0-9_-]*)$_wordEnd',
      tag: Tags.modifierKeyword,
    ),
    Matcher.regex('$_wordStart--$_wordEnd', tag: Tags.operator),
  ]);

  /// A command ends at a comment, a list or pipe operator, a closing `)`,
  /// or the end of a line that isn't continued by a trailing `\`,
  /// keeping `&>` and `&>>` as redirections.
  static final Matcher _commandEnd = Matcher.options([
    _comment,
    Matcher.regex(r'(?=[;|)]|&(?!>))|(?<!\\)$'),
  ]);

  static final Matcher _commandArgument = Matcher.options([
    _redirection,
    _flags,
    // Arguments such as `name=value` after `export`, `local`, or `make`.
    _assignment,
    _wordAtoms,
    _standaloneNumber,
    // The command of a process substitution, such as `<(sort a.txt)`.
    _subshell,
    // The closing bracket and comparisons of a `[ ... ]` or `[[ ... ]]` test,
    // which are standalone words.
    Matcher.regex('$_wordStart\\]\\]?$_wordEnd', tag: Tags.punctuation),
    // The unquoted pattern after `=~`, such as `^(foo|bar)`, stays one word
    // so its groups and alternation don't read as subshells and pipes.
    Matcher.capture(
      '$_wordStart'
      r'''(=~)([ \t]+)((?:[^\s"'$`\\]|\\.)+)''',
      captures: const [Tags.operator, Tags.whitespace, Tags.unquotedString],
    ),
    Matcher.regex(
      '$_wordStart'
      r'(?:==|!=|=~|[=!])(?=\s|$)',
      tag: Tags.operator,
    ),
    _unquotedFallback,
  ]);

  /// Arguments of declaration commands, such as `local` and `export`,
  /// where a bare name, such as `name` in `local name`, is a variable.
  static final Matcher _declarationArgument = Matcher.options([
    Matcher.regex(
      '$_wordStart$_identifierPattern$_wordEnd',
      tag: Tags.variable,
    ),
    _commandArgument,
  ]);

  /// Arguments of `case`, where the `in` after its subject is a keyword.
  static final Matcher _caseArgument = Matcher.options([
    Matcher.regex(
      '${_wordStart}in$_wordEnd',
      tag: const Tag('in', parent: Tags.keyword),
    ),
    _commandArgument,
  ]);

  static Matcher _command(Matcher begin, [Matcher? arguments]) =>
      Matcher.wrapped(
        begin: begin,
        end: _commandEnd,
        content: arguments ?? _commandArgument,
        literal: false,
      );

  static final Matcher _arrayLiteral = Matcher.wrapped(
    begin: Matcher.regex(
      r'(?<==)\(',
      tag: const Tag('begin', parent: Tags.arrayLiteral),
    ),
    end: Matcher.verbatim(
      ')',
      tag: const Tag('end', parent: Tags.arrayLiteral),
    ),
    content: Matcher.options([
      _comment,
      _wordAtoms,
      _standaloneNumber,
      _unquotedFallback,
    ]),
    literal: false,
    tag: Tags.arrayLiteral,
  );

  static final Matcher _assignment = Matcher.wrapped(
    // The name can carry a subscript, such as `map[key]=value`.
    begin: Matcher.capture(
      '($_identifierPattern(?:\\[[^\\[\\]]+\\])?)(\\+?=)',
      captures: const [Tags.variable, Tags.operator],
    ),
    end: Matcher.regex(_wordEnd),
    content: Matcher.options([
      _arrayLiteral,
      _assignmentBoolean,
      _standaloneNumber,
      _wordAtoms,
      _unquotedFallback,
    ]),
  );

  /// Arithmetic command `(( ... ))`.
  static final Matcher _arithmeticCommand = Matcher.wrapped(
    begin: Matcher.verbatim('((', tag: Tags.punctuation),
    end: Matcher.regex(_arithmeticEnd, tag: Tags.punctuation),
    content: _arithmeticContent,
    literal: false,
  );

  /// Subshell `( ... )`, leaving `(( ... ))` to [_arithmeticCommand].
  ///
  /// Nested subshells are counted instead of recursed into
  /// so long runs of unclosed `(` can't overflow the stack.
  static final Matcher _subshell = Matcher.wrapped(
    begin: Matcher.regex(r'\((?!\()', tag: Tags.punctuation),
    end: Matcher.verbatim(')', tag: Tags.punctuation),
    nestable: true,
    content: Matcher.include(() => _statements),
    literal: false,
  );

  static final Matcher _functionDefinition = Matcher.options([
    Matcher.capture(
      '(function)([ \\t]+)($_commandNamePattern)',
      captures: const [
        Tag('function', parent: Tags.declarationKeyword),
        Tags.whitespace,
        Tags.function,
      ],
    ),
    Matcher.regex(
      '$_commandNamePattern(?=[ \\t]*\\([ \\t]*\\))',
      tag: Tags.function,
    ),
  ]);

  /// The loop variable after `for`, such as `f` in `for f in`.
  static final Matcher _forHeader = Matcher.capture(
    '(for)([ \\t]+)($_identifierPattern)',
    captures: const [
      Tag('for', parent: Tags.controlKeyword),
      Tags.whitespace,
      Tags.variable,
    ],
  );

  /// Control keywords that stay in statement position so
  /// the command or test that follows is also tokenized as a statement.
  static const Set<String> _statementKeywords = {
    'if',
    'then',
    'else',
    'elif',
    'fi',
    'while',
    'until',
    'do',
    'done',
    'esac',
    'for',
  };

  static const Set<String> _declarationCommands = {
    'declare',
    'typeset',
    'local',
    'export',
    'readonly',
    'unset',
    'alias',
    'unalias',
    'integer',
    'float',
  };

  static const Set<String> _builtInCommands = {
    ':',
    '.',
    'autoload',
    'bg',
    'bind',
    'bindkey',
    'builtin',
    'caller',
    'cd',
    'command',
    'compgen',
    'complete',
    'compopt',
    'dirs',
    'disown',
    'echo',
    'emulate',
    'enable',
    'eval',
    'exec',
    'fc',
    'fg',
    'getopts',
    'hash',
    'help',
    'history',
    'jobs',
    'kill',
    'let',
    'logout',
    'mapfile',
    'popd',
    'print',
    'printf',
    'pushd',
    'pwd',
    'read',
    'readarray',
    'set',
    'setopt',
    'shift',
    'shopt',
    'source',
    'suspend',
    'test',
    'times',
    'trap',
    'type',
    'ulimit',
    'umask',
    'unsetopt',
    'vared',
    'wait',
    'whence',
    'zmodload',
    'zparseopts',
    'zstyle',
  };

  static Matcher _keyword(String word, Tag parent) =>
      Matcher.verbatim(word, tag: Tag(word, parent: parent));

  /// Words with their own tag in command position, where all but
  /// [_statementKeywords] begin a command that takes arguments.
  static final Map<String, Matcher> _knownCommands = {
    for (final word in _statementKeywords)
      word: _keyword(word, Tags.controlKeyword),
    'case': _command(_keyword('case', Tags.controlKeyword), _caseArgument),
    for (final word in const ['break', 'continue', 'return', 'exit'])
      word: _command(_keyword(word, Tags.controlKeyword)),
    'in': _command(_keyword('in', Tags.keyword)),
    'true': _command(Matcher.verbatim('true', tag: Tags.trueLiteral)),
    'false': _command(Matcher.verbatim('false', tag: Tags.falseLiteral)),
    for (final word in _declarationCommands)
      word: _command(
        _keyword(word, Tags.declarationKeyword),
        _declarationArgument,
      ),
    for (final word in _builtInCommands)
      word: _command(Matcher.verbatim(word, tag: _builtInCommand)),
  };

  static final Matcher _genericCommand = _command(
    Matcher.regex(_commandNamePattern, tag: Tags.function),
  );

  static final Matcher _commandDispatch = Matcher.select(
    // A word right after a redirection, such as `done < input.txt`,
    // is its target rather than a command name.
    '(?<![<>][ \\t]*)$_commandNamePattern',
    (match) => _knownCommands[match[0]!] ?? _genericCommand,
  );

  static final Matcher _statements = Matcher.options([
    _comment,
    Matcher.regex(
      r';;&?|;&|&&|\|\||\|&|\||&(?!>)|!(?=[\s(]|$)',
      tag: Tags.operator,
    ),
    Matcher.verbatim(';', tag: Tags.punctuation),
    _arithmeticCommand,
    _subshell,
    _redirection,
    _functionDefinition,
    _assignment,
    _forHeader,
    _commandDispatch,
    // A command can also start without a name, as in `"$CMD" arg`,
    // a `[ -f "$file" ]` test, or the `-d "$dir" ]]` after its `&&`.
    _command(
      Matcher.options([
        _strings,
        _expansions,
        _flags,
        Matcher.regex(r'\[\[?(?=\s|$)', tag: Tags.punctuation),
      ]),
    ),
    // Brace groups, such as `{ ...; }`, and tokens no other rule took
    // degrade to punctuation and plain text.
    _escape,
    Matcher.regex(r'[)\[\]{}]', tag: Tags.punctuation),
    _unquotedFallback,
  ]);
}
