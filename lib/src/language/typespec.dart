import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting TypeSpec,
/// a language for designing APIs and the data they exchange.
///
/// The syntax follows the [TypeSpec language guide][].
///
/// [TypeSpec language guide]:
///   https://typespec.io/docs/language-basics/overview/
@internal
final class TypeSpecGrammar extends MatcherGrammar {
  const TypeSpecGrammar();

  /// A character that can start an unquoted name,
  /// such as a letter, `_`, `$`, or an emoji.
  static const String _identifierStart = r'[_$\p{ID_Start}\p{So}]';

  /// A character that can come after [_identifierStart] in a name.
  static const String _identifierPart = r'[$\p{ID_Continue}\p{So}]';

  /// The pattern for a single name, such as `Pet` or `` `last visit` ``.
  ///
  /// A name in backticks can contain any text, such as `` `Cost (USD)` ``,
  /// so it only ends at the closing backtick or the end of the line.
  static const String _identifier =
      '(?:$_identifierStart$_identifierPart*|`[^`]*(?:`|\$))';

  /// The pattern for a name before a colon, such as `limit` in `limit?: int32`.
  ///
  /// A name before a double colon, such as `url` in `Pet.url::type`,
  /// refers to an existing member instead, so it doesn't match.
  static const String _member = '$_identifier(?=\\s*(?:\\?\\s*)?:(?!:))';

  /// The keywords that declare a name, each with the tag for that name.
  ///
  /// The `enum` and `namespace` keywords aren't included,
  /// since [_enum] and [_namespace] also match what follows the name.
  static const Map<String, Tag> _declarations = {
    'model': Tags.type,
    'scalar': Tags.type,
    'interface': Tags.type,
    'union': Tags.type,
    'alias': Tags.type,
    'op': Tags.function,
    'fn': Tags.function,
    'dec': Tags.annotation,
    'init': Tags.constructor,
    'const': SchemaTokens.constant,
  };

  @override
  List<Matcher> get matchers => [_parentheses, _common];

  /// A `namespace` or `using` statement, such as `using TypeSpec.Http`.
  ///
  /// Each part of the name is an ordinary identifier,
  /// even if it's capitalized or a keyword.
  static final Matcher _namespace = Matcher.wrapped(
    begin: Matcher.keywords([
      'namespace',
      'using',
    ], baseTag: Tags.declarationKeyword),
    // A missing `;` shouldn't extend the name onto the next line.
    end: Matcher.regex(r'(?=[;{}/]|$)'),
    content: Matcher.options([
      Matcher.regex(_identifier, tag: Tags.identifier),
      Matcher.verbatim('.', tag: Tags.accessor),
    ]),
    literal: false,
  );

  /// An `enum` declaration, including its members.
  ///
  /// The members are constants, even if they're capitalized like types.
  static final Matcher _enum = Matcher.wrapped(
    begin: SchemaTokens.declaration('enum', Tags.type, name: _identifier),
    // Stop at a `;` to recover from a missing `}`.
    end: Matcher.regex(r'\}|(?=;)', tag: Tags.punctuation),
    content: Matcher.options([
      _parentheses,
      // A spread names another enum, such as `...Colors`.
      Matcher.regex('(?<=\\.\\.\\.\\s*)$_identifier', tag: Tags.type),
      Matcher.regex(_identifier, tag: SchemaTokens.constant),
      _common,
    ]),
    literal: false,
  );

  /// A parenthesized list, such as parameters or decorator arguments.
  ///
  /// Names before a colon are parameters here instead of properties.
  /// Try this before [_common], which matches `(` as plain punctuation.
  static final Matcher _parentheses = Matcher.wrapped(
    begin: Matcher.verbatim('(', tag: Tags.punctuation),
    // Stop at a `;` or `}` to recover from a missing `)`.
    end: Matcher.regex(r'\)|(?=[;}])', tag: Tags.punctuation),
    nestable: true,
    literal: false,
    content: Matcher.options([
      _braces,
      Matcher.regex(_member, tag: Tags.parameter),
      _common,
    ]),
  );

  /// A model or object inside [_parentheses], such as `#{explode: true}`.
  ///
  /// Its members are properties instead of parameters,
  /// and a `;` between them doesn't end the surrounding list.
  static final Matcher _braces = Matcher.wrapped(
    begin: Matcher.regex(r'#?\{', tag: Tags.punctuation),
    end: Matcher.verbatim('}', tag: Tags.punctuation),
    nestable: true,
    literal: false,
    content: _common,
  );

  /// The default rules for code, such as names, keywords, and [_symbols].
  ///
  /// Contexts with more specific rules, such as [_enum], try those first.
  static final Matcher _common = Matcher.options([
    // Most names start with an ASCII letter, so they skip the symbol rules.
    Matcher.select(r'[\W\d]', (_) => _symbols),
    // Check for properties before keywords and built-in types,
    // since they can share a name, such as in `url: url`.
    Matcher.regex(_member, tag: Tags.property),
    // Require a whole word, since the `\b` in these rules
    // would match only the `string` in a name such as `string$id`.
    Matcher.select('\\w+(?!$_identifierPart)', (_) => _words),
    // An operation in an interface can omit `op`, such as `list(): Pet[]`.
    Matcher.regex('$_identifier(?=\\s*\\()', tag: Tags.function),
    // Before a `<`, only a lowercase name is likely to be an operation,
    // such as `update<T>()`. A capitalized one is likely a type.
    Matcher.regex('\\p{Ll}$_identifierPart*(?=\\s*<)', tag: Tags.function),
    // A lowercase name where a type is expected is likely a custom scalar,
    // such as `uuid` in `id: uuid`.
    Matcher.regex('(?<=[:<|&]\\s*|\\bextends\\s+)$_identifier', tag: Tags.type),
    // Types and template parameters, such as `T`, are usually capitalized.
    Matcher.regex('\\p{Lu}$_identifierPart*', tag: Tags.type),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ]);

  /// The rules for tokens that start with a symbol or digit,
  /// such as comments, decorators, and strings.
  static final Matcher _symbols = Matcher.options([
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    SchemaTokens.docComment,
    SchemaTokens.blockComment,
    Matcher.regex('@@?$_identifier(?:\\.$_identifier)*', tag: Tags.annotation),
    // A `#` before a bracket is part of a value, such as `#{id: 1}`.
    // Otherwise, it starts a directive, such as `#suppress`.
    Matcher.regex(r'#[{\[]|[{}()\[\]<>;]', tag: Tags.punctuation),
    Matcher.regex(r'#\w+', tag: Tags.preprocessorDirective),
    // Try binary numbers first so their `0` isn't matched as a decimal.
    Matcher.regex(r'0b[01]+', tag: Tags.integerLiteral),
    SchemaTokens.numbers,
    Matcher.regex(r'\.\.\.|[=?|&]', tag: Tags.operator),
    // A lowercase name after an accessor is a property, such as in `Pet.url`,
    // even if it's also a keyword or built-in type.
    // Leave operations, such as `Pets.update<T>`, to the rules for names.
    Matcher.capture(
      '(::|\\.)(\\p{Ll}$_identifierPart*)(?!$_identifierPart|\\s*[(<])',
      captures: [Tags.accessor, Tags.property],
    ),
    Matcher.regex(r'::|\.', tag: Tags.accessor),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    // Try `"""` first so it isn't matched as an empty string.
    _string('"""', '"""', Tags.tripleQuoteString),
    // An unfinished single-line string ends with its line.
    _string('"', r'"|$', Tags.doubleQuoteString),
  ]);

  /// The rules for words with a fixed meaning,
  /// such as keywords, literals, and [_builtInTypes].
  static final Matcher _words = Matcher.options([
    _namespace,
    _enum,
    for (final MapEntry(key: keyword, value: tag) in _declarations.entries)
      SchemaTokens.declaration(keyword, tag, name: _identifier),
    Matcher.keywords(['import'], baseTag: Tags.declarationKeyword),
    Matcher.keywords([
      'extends',
      'is',
      'extern',
      'internal',
      'auto',
    ], baseTag: Tags.modifierKeyword),
    Matcher.keywords(['valueof', 'typeof'], baseTag: Tags.operator),
    Matcher.regex(r'true\b', tag: Tags.trueLiteral),
    Matcher.regex(r'false\b', tag: Tags.falseLiteral),
    Matcher.regex(r'null\b', tag: Tags.nullLiteral),
    _builtInTypes,
  ]);

  /// The names of types that are built in to TypeSpec,
  /// such as `string`, `Record`, and `void`.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'bytes',
    'string',
    'boolean',
    'url',
    'numeric',
    'integer',
    'safeint',
    for (final width in const [8, 16, 32, 64]) ...['int$width', 'uint$width'],
    'float',
    'float32',
    'float64',
    'decimal',
    'decimal128',
    'plainDate',
    'plainTime',
    'utcDateTime',
    'offsetDateTime',
    'unixTimestamp32',
    'duration',
    'Array',
    'Record',
    'TypeRef',
    'unknown',
    'never',
    'void',
  ]);

  /// A string that supports escapes and [_interpolation].
  ///
  /// The [begin] delimiter is matched literally,
  /// while [end] is a regular expression pattern.
  /// The whole string is tagged with [tag], including its delimiters.
  static Matcher _string(String begin, String end, Tag tag) => Matcher.wrapped(
    begin: Matcher.verbatim(begin, tag: Tag('begin', parent: tag)),
    end: Matcher.regex(end, tag: Tag('end', parent: tag)),
    content: Matcher.options([
      SchemaTokens.escape,
      _interpolation,
      // Any delimiter left over is plain text, such as the `$` in `$5`.
      Matcher.regex(r'[^"\\$]+|["\\$]', tag: Tags.stringContent),
    ]),
    tag: tag,
  );

  /// An expression inside a string, such as `${name}`.
  static final Matcher _interpolation = Matcher.wrapped(
    begin: Matcher.verbatim(
      r'${',
      tag: const Tag('begin', parent: Tags.stringInterpolation),
    ),
    // An unfinished interpolation ends with its line.
    end: Matcher.regex(
      r'\}|$',
      tag: const Tag('end', parent: Tags.stringInterpolation),
    ),
    content: Matcher.include(() => _common),
    literal: false,
    tag: Tags.stringInterpolation,
  );
}
