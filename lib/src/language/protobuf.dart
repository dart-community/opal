import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';

/// Lexical highlighting for Protocol Buffers schemas.
/// The same rules apply to a whole file and a snippet without a header.
@internal
final class ProtobufGrammar extends MatcherGrammar {
  const ProtobufGrammar();

  /// A single name, such as `user_id` or `SearchRequest`.
  static const String _identifier = r'[a-zA-Z_]\w*';

  /// A single hexadecimal digit of either case.
  static const String _hexDigit = r'[\da-fA-F]';

  @override
  List<Matcher> get matchers => [
    Matcher.regex(r'[{}()\[\]<>;]', tag: Tags.punctuation),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    // Keep a leading sign or decimal point with the number.
    _numbers,
    Matcher.regex(r'[=+-]', tag: Tags.operator),
    Matcher.verbatim('.', tag: Tags.accessor),
    _names,
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    _blockComment,
    _string('"', Tags.doubleQuoteString),
    _string("'", Tags.singleQuoteString),
  ];

  /// Keywords, types, and other names, with contextual uses tried first.
  static final Matcher _names = Matcher.options([
    // Headers have quoted values, unlike fields named `syntax` or `edition`.
    for (final header in const ['edition', 'syntax'])
      Matcher.regex(
        '$header(?=\\s*=\\s*["\'])',
        tag: Tag(header, parent: Tags.declarationKeyword),
      ),
    // A field or option name can also be a keyword, such as `message`.
    // A custom option can end in `)` before the assignment.
    Matcher.regex(r'[a-z_]\w*(?=\s*(?:\)\s*)?[=:])', tag: Tags.property),
    // Edition 2024 also uses `option` as an import modifier.
    Matcher.regex(
      r'(?<=\bimport\s+)option\b',
      tag: const Tag('option', parent: Tags.modifierKeyword),
    ),
    // Part of a dotted name can also be a keyword or a built-in type,
    // such as `service` in `envoy.service.auth`.
    Matcher.select(
      '(?<!\\.)$_identifier\\b(?!\\.)',
      (match) => _knownNames[match[0]] ?? _ordinaryName,
    ),
    _ordinaryName,
  ]);

  /// The names of the scalar types, such as `int32`, and of `map`.
  static final List<String> _builtInTypes = [
    'bool',
    'bytes',
    'double',
    'float',
    'map',
    'string',
    for (final family in const ['int', 'uint', 'sint', 'fixed', 'sfixed'])
      for (final width in const [32, 64]) '$family$width',
  ];

  /// The matchers for keywords, built-in types, and named literals,
  /// keyed by the name they match.
  static final Map<String, Matcher> _knownNames = {
    for (final (keyword, nameTag) in const [
      ('enum', Tags.type),
      ('group', Tags.type),
      ('message', Tags.type),
      ('oneof', Tags.property),
      ('rpc', Tags.function),
      ('service', Tags.type),
    ])
      keyword: _declaration(keyword, nameTag),
    ..._keywords([
      'extend',
      'extensions',
      'import',
      'option',
      'package',
      'reserved',
    ], Tags.declarationKeyword),
    ..._keywords([
      'export',
      'local',
      'optional',
      'public',
      'repeated',
      'required',
      'stream',
      'weak',
    ], Tags.modifierKeyword),
    ..._keywords(['max', 'returns', 'to'], Tags.keyword),
    for (final type in _builtInTypes)
      type: Matcher.verbatim(type, tag: Tags.builtInType),
    for (final literal in const ['inf', 'nan'])
      literal: Matcher.verbatim(literal, tag: Tags.floatLiteral),
    'true': Matcher.verbatim('true', tag: Tags.trueLiteral),
    'false': Matcher.verbatim('false', tag: Tags.falseLiteral),
  };

  /// The declaration determines the name's role regardless of its casing.
  static Matcher _declaration(String keyword, Tag nameTag) {
    final tag = Tag(keyword, parent: Tags.declarationKeyword);
    return Matcher.options([
      Matcher.capture(
        '($keyword)(\\s+)($_identifier)',
        captures: [tag, Tags.whitespace, nameTag],
      ),
      Matcher.verbatim(keyword, tag: tag),
    ]);
  }

  /// Matchers for [words], each tagged with its own name under [parent].
  static Map<String, Matcher> _keywords(List<String> words, Tag parent) => {
    for (final word in words)
      word: Matcher.verbatim(word, tag: Tag(word, parent: parent)),
  };

  /// A name with no special meaning, tagged by its casing or a following `{`.
  static final Matcher _ordinaryName = Matcher.options([
    // A nested option can omit its colon, such as `additional_bindings {`.
    // Unlike other properties, it's tried after the keywords so that
    // an unfinished `message {` keeps its tag.
    Matcher.regex(r'[a-z_]\w*(?=\s*\{)', tag: Tags.property),
    // Enum values and feature settings conventionally use all caps.
    Matcher.regex(
      r'[A-Z][A-Z0-9_]+\b',
      tag: const Tag('constant', parent: Tags.specialIdentifier),
    ),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ]);

  /// Digits with a decimal point, such as `1.5`, `1.`, or `.5`.
  static const String _fraction = r'(?:\d+\.\d*|\.\d+)';

  /// A decimal exponent, such as `e10` or `E-5`.
  static const String _exponent = r'[eE][+-]?\d+';

  /// Optionally signed numbers, such as `42`, `0xFF`, `-1.5e3`, or `-inf`.
  ///
  /// Floats come first so an integer doesn't take their leading digits.
  static final Matcher _numbers = Matcher.options([
    // Without a sign, these can also be names, so [_knownNames] has them.
    Matcher.regex(r'[+-](?:inf|nan)\b', tag: Tags.floatLiteral),
    Matcher.regex(
      '[+-]?(?:$_fraction(?:$_exponent)?|\\d+$_exponent)',
      tag: Tags.floatLiteral,
    ),
    Matcher.regex('[+-]?(?:0[xX]$_hexDigit+|\\d+)', tag: Tags.integerLiteral),
  ]);

  /// A `/* ... */` comment, which ends at the first `*/` without nesting.
  static final Matcher _blockComment = Matcher.wrapped(
    begin: Matcher.verbatim(
      '/*',
      tag: const Tag('begin', parent: Tags.blockComment),
    ),
    end: Matcher.verbatim(
      '*/',
      tag: const Tag('end', parent: Tags.blockComment),
    ),
    content: Matcher.regex(
      r'(?:[^*]|\*(?!/))+',
      tag: const Tag('content', parent: Tags.blockComment),
    ),
    tag: Tags.blockComment,
  );

  /// An escape sequence in a string, such as `\n`, `\x1F`, or `\u00E9`.
  static final Matcher _escape = Matcher.regex(
    r'\\(?:[0-7]{1,3}|'
    '[xX]$_hexDigit{1,2}|u$_hexDigit{4}|U$_hexDigit{8}|.)',
    tag: Tags.stringEscape,
  );

  /// A string delimited by [quote] and tagged as a whole with [tag].
  static Matcher _string(String quote, Tag tag) => Matcher.wrapped(
    begin: Matcher.verbatim(quote, tag: Tag('begin', parent: tag)),
    // An unfinished string ends with its line so the next field stays visible.
    end: Matcher.regex('$quote|\$', tag: Tag('end', parent: tag)),
    content: Matcher.options([
      _escape,
      // A trailing backslash has nothing to escape.
      Matcher.regex('[^$quote\\\\]+|\\\\', tag: Tags.stringContent),
    ]),
    tag: tag,
  );
}
