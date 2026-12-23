import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'protobuf_shared.dart';

/// Lexical highlighting for Protocol Buffers schemas.
/// The same rules apply to a whole file and a snippet without a header.
@internal
final class ProtobufGrammar extends MatcherGrammar {
  const ProtobufGrammar();

  @override
  List<Matcher> get matchers => [
    Matcher.regex(r'[{}()\[\]<>;]', tag: Tags.punctuation),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    // Keep the sign with the number.
    // Leave bare `inf` and `nan` to `_names` so
    // they can still be part of a dotted name.
    Matcher.regex(r'[+-](?:inf|nan)\b', tag: Tags.floatLiteral),
    ProtobufTokens.numbers,
    Matcher.regex(r'[=+-]', tag: Tags.operator),
    Matcher.verbatim('.', tag: Tags.accessor),
    _names,
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    _blockComment,
    ProtobufTokens.strings,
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
      '(?<!\\.)${ProtobufTokens.identifier}\\b(?!\\.)',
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
        '($keyword)(\\s+)(${ProtobufTokens.identifier})',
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
    Matcher.regex(r'[A-Z][A-Z0-9_]+\b', tag: ProtobufTokens.constant),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
    Matcher.regex(ProtobufTokens.identifier, tag: Tags.identifier),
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
}
