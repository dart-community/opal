import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting Protobuf Text Format messages.
///
/// The schema of a message isn't available,
/// so names are tagged by their casing and the tokens next to them.
@internal
final class TextProtoGrammar extends MatcherGrammar {
  const TextProtoGrammar();

  /// The pattern for the colon or opening delimiter after a field's name.
  ///
  /// Messages and lists of messages can omit the colon,
  /// so an opening `{`, `<`, or `[` is enough to identify a field.
  /// In an extension field, such as `[priority]: HIGH`,
  /// the closing `]` of the name comes first.
  ///
  /// A `[` followed by another name starts an extension field instead,
  /// so `READY` stays an enum value in `state: READY [jobs.retry]: 3`.
  static const String _valueStart = r'\s*(?:\]\s*)?(?:[:{<]|\[(?!\s*\w))';

  /// The pattern for two or more names joined by dots,
  /// such as `jobs.retry_count`.
  static const String _dottedName = '${SchemaTokens.identifier}(?:\\.\\w+)+';

  @override
  List<Matcher> get matchers => [
    // Punctuation and field names make up most of a message,
    // so try them before the less common rules.
    Matcher.regex(r'[{}<>\[\]]', tag: Tags.punctuation),
    Matcher.regex(r'[:,;]', tag: Tags.separator),
    // Field names can also be literal names, such as `inf` or `true`.
    Matcher.regex(
      '${SchemaTokens.identifier}(?=$_valueStart)',
      tag: Tags.property,
    ),
    SchemaTokens.strings,
    Matcher.regex(r'#.*', tag: Tags.lineComment),
    // A slash distinguishes an `Any` type URL such as `[types-v2/jobs.Job]`
    // from an extension, even if the opening bracket is on the previous line.
    // Without the check for what's before it, each part of a long
    // hyphenated name would rescan the rest of the name for a slash.
    Matcher.regex(r'(?<=(?:^|\[)\s*)[\w.~-]+/[\w./~-]*', tag: Tags.type),
    Matcher.regex(_dottedName, tag: Tags.property),
    Matcher.regex(r'(?:true|True|t)\b', tag: Tags.trueLiteral),
    Matcher.regex(r'(?:false|False|f)\b', tag: Tags.falseLiteral),
    Matcher.regex(
      r'[+-]?(?:inf(?:inity)?|nan)\b',
      caseSensitive: false,
      tag: Tags.floatLiteral,
    ),
    SchemaTokens.numbers,
    Matcher.regex(r'[+-]', tag: Tags.operator),
    // Unfinished or unusual extension names and type URLs
    // can leave these between ordinary names.
    Matcher.regex(r'[./]', tag: Tags.accessor),
    // Enum values conventionally use all caps.
    Matcher.regex(r'[A-Z][A-Z0-9_]*\b', tag: SchemaTokens.constant),
    Matcher.regex(SchemaTokens.identifier, tag: Tags.identifier),
  ];
}
