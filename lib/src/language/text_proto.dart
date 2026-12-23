import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'protobuf_shared.dart';

/// Lexical highlighting for Protobuf Text Format messages.
///
/// The schema of a message isn't available,
/// so names are tagged by their casing and the tokens next to them.
@internal
final class TextProtoGrammar extends MatcherGrammar {
  const TextProtoGrammar();

  /// The colon or opening delimiter that follows a field's name.
  ///
  /// Messages and lists of messages can omit the colon,
  /// so an opening `{`, `<`, or `[` is enough to identify a field.
  /// In an extension field, such as `[priority]: HIGH`,
  /// the closing `]` of the name comes first.
  ///
  /// A `[` followed by another name starts an extension field instead,
  /// so `READY` stays an enum value in `state: READY [jobs.retry]: 3`.
  static const String _valueStart = r'\s*(?:\]\s*)?(?:[:{<]|\[(?!\s*\w))';

  /// Two or more names joined by dots, such as `jobs.retry_count`.
  static const String _dottedName = '${ProtobufTokens.identifier}(?:\\.\\w+)+';

  @override
  List<Matcher> get matchers => [
    // Punctuation and field names make up most of a message,
    // so try them before the less common rules.
    Matcher.regex(r'[{}<>\[\]]', tag: Tags.punctuation),
    Matcher.regex(r'[:,;]', tag: Tags.separator),
    // Field names can also be literal names, such as `inf` or `true`.
    Matcher.regex(
      '${ProtobufTokens.identifier}(?=$_valueStart)',
      tag: Tags.property,
    ),
    ProtobufTokens.strings,
    Matcher.regex(r'#.*', tag: Tags.lineComment),
    // Only extension names and the type URLs of `Any` messages
    // join names with dots,
    // so they're recognized even without a closing bracket.
    Matcher.regex('$_dottedName/[\\w./]*', tag: Tags.type),
    Matcher.regex(_dottedName, tag: Tags.property),
    Matcher.regex(r'(?:true|True|t)\b', tag: Tags.trueLiteral),
    Matcher.regex(r'(?:false|False|f)\b', tag: Tags.falseLiteral),
    Matcher.regex(
      r'[+-]?(?:inf(?:inity)?|nan)\b',
      caseSensitive: false,
      tag: Tags.floatLiteral,
    ),
    ProtobufTokens.numbers,
    Matcher.regex(r'[+-]', tag: Tags.operator),
    // Unfinished or unusual extension names and type URLs
    // can leave these between ordinary names.
    Matcher.regex(r'[./]', tag: Tags.accessor),
    // Enum values conventionally use all caps.
    Matcher.regex(r'[A-Z][A-Z0-9_]*\b', tag: ProtobufTokens.constant),
    Matcher.regex(ProtobufTokens.identifier, tag: Tags.identifier),
  ];
}
