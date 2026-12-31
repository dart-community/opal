import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting Protocol Buffers schemas.
///
/// The same rules apply to a whole file and to a snippet without a header.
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
    SchemaTokens.numbers,
    Matcher.regex(r'[=+-]', tag: Tags.operator),
    Matcher.verbatim('.', tag: Tags.accessor),
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    SchemaTokens.blockComment,
    SchemaTokens.strings,
    // Names have the most rules, so try them after the other tokens.
    _names,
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
    SchemaTokens.qualifiedNamePart,
    _builtInTypes,
    _keywords,
    Matcher.regex(r'(?:inf|nan)\b', tag: Tags.floatLiteral),
    SchemaTokens.booleans,

    // A nested option can omit its colon, such as `additional_bindings {`.
    // Unlike other properties, it's tried after the keywords so that
    // an unfinished `message {` keeps its tag.
    Matcher.regex(r'[a-z_]\w*(?=\s*\{)', tag: Tags.property),
    // The `=` distinguishes a type in `UUID id = 1` from an enum value
    // followed by another option, such as `state: READY retry: true`.
    Matcher.regex(r'[A-Z]\w*(?=\s+\w+\s*=)', tag: Tags.type),
    Matcher.regex(r'[A-Z](?=\s*=)', tag: SchemaTokens.constant),
    Matcher.regex(r'[A-Z][A-Z0-9_]+\b', tag: SchemaTokens.constant),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
    Matcher.regex(SchemaTokens.identifier, tag: Tags.identifier),
  ]);

  /// The names of built-in types: the scalar types, such as `int32`, and `map`.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'bool',
    'bytes',
    'double',
    'float',
    'map',
    'string',
    for (final family in const ['int', 'uint', 'sint', 'fixed', 'sfixed'])
      for (final width in const [32, 64]) '$family$width',
  ]);

  /// The keywords, such as `repeated`, `returns`, and `message`.
  ///
  /// Those that declare something, such as `message`,
  /// also match the name that follows them.
  static final Matcher _keywords = Matcher.options([
    for (final (keyword, nameTag) in const [
      ('enum', Tags.type),
      ('group', Tags.type),
      ('message', Tags.type),
      ('oneof', Tags.property),
      ('package', Tags.identifier),
      ('rpc', Tags.function),
      ('service', Tags.type),
    ])
      SchemaTokens.declaration(keyword, nameTag),
    Matcher.keywords([
      'extend',
      'extensions',
      'import',
      'option',
      'reserved',
    ], baseTag: Tags.declarationKeyword),
    Matcher.keywords([
      'export',
      'local',
      'optional',
      'public',
      'repeated',
      'required',
      'stream',
      'weak',
    ], baseTag: Tags.modifierKeyword),
    Matcher.keywords(['max', 'returns', 'to']),
  ]);
}
