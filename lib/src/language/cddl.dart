import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';

/// A grammar for highlighting CDDL (Concise Data Definition Language) schemas,
/// as defined by RFC 8610 and updated by RFC 9682.
@internal
final class CddlGrammar extends MatcherGrammar {
  const CddlGrammar();

  /// The pattern for a name, such as `tstr`, `order-id`, or `$$extension`.
  ///
  /// Names can contain dots, so `min..max` is a single name,
  /// while `min .. max` is a range.
  static const String _identifier = r'[a-zA-Z_@$](?:[.-]*[\w@$])*';

  /// The pattern for the assignment in a definition: `=`, `/=`, or `//=`.
  ///
  /// This doesn't match the start of the `=>` after a map key.
  static const String _assignment = r'/{0,2}=(?!>)';

  /// The pattern for an unsigned integer, such as `42`, `0x2A`, or `0b1010`.
  static const String _uint = r'(?:0[xX][\da-fA-F]+|0[bB][01]+|\d+)';

  @override
  List<Matcher> get matchers => [
    Matcher.regex(r';.*', tag: Tags.lineComment),
    Matcher.regex(r'[{}()\[\]<>]', tag: Tags.punctuation),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    Matcher.regex(r'//=|/=|//|=>|\.\.\.?|[=/+*?^&~]', tag: Tags.operator),
    // Control operators, such as `.size`, are extensible, so accept any name.
    Matcher.regex('\\.$_identifier', tag: Tags.operator),
    // Leave the type inside `#6.<tag>` or `#7.<0..23>` to the other matchers.
    Matcher.regex('#[67]\\.(?=<)|#\\d\\.$_uint|#\\d?', tag: Tags.builtInType),
    // Strings come before names so the `h` in `h'00'` isn't taken as a name.
    _strings,
    // An assignment after a name, or after its parameters as in `page<t> =`,
    // tells a definition apart from a reference, such as `page<item>`.
    Matcher.regex(
      '$_identifier(?=(?:<[^<>;]*>)?\\s*$_assignment)',
      tag: Tags.function,
    ),
    Matcher.regex('$_identifier(?=\\s*:)', tag: Tags.property),
    // Look up the whole name so `uint-count` isn't split after `uint`.
    Matcher.select(_identifier, (match) {
      final name = match[0]!;
      return Matcher.verbatim(name, tag: _preludeTags[name] ?? Tags.variable);
    }),
    _numbers,
  ];

  /// The tags for names in the standard prelude, such as `tstr` and `nil`.
  ///
  /// RFC 8610, Appendix D defines these names for use in any schema.
  static final Map<String, Tag> _preludeTags = {
    for (final name in const [
      'any',
      'uint',
      'nint',
      'int',
      'bstr',
      'bytes',
      'tstr',
      'text',
      'tdate',
      'time',
      'number',
      'biguint',
      'bignint',
      'bigint',
      'integer',
      'unsigned',
      'decfrac',
      'bigfloat',
      'eb64url',
      'eb64legacy',
      'eb16',
      'encoded-cbor',
      'uri',
      'b64url',
      'b64legacy',
      'regexp',
      'mime-message',
      'cbor-any',
      'float16',
      'float32',
      'float64',
      'float16-32',
      'float32-64',
      'float',
      'bool',
    ])
      name: Tags.builtInType,
    'true': Tags.trueLiteral,
    'false': Tags.falseLiteral,
    'nil': Tags.nullLiteral,
    'null': Tags.nullLiteral,
    'undefined': const Tag('undefined', parent: Tags.literal),
  };

  /// Integers and floats, such as `-1`, `0x7f`, `1.25e-3`, or `0x1.8p-12`.
  ///
  /// Floats come first so an integer doesn't take their leading digits.
  /// A decimal point needs a digit after it, so `0..255` stays a range.
  static final Matcher _numbers = Matcher.options([
    Matcher.regex(
      r'-?0x[\da-f]+(?:\.[\da-f]+)?p[+-]?\d+',
      caseSensitive: false,
      tag: Tags.floatLiteral,
    ),
    // Exponents come first so `1.25e-3` isn't split after `1.25`.
    Matcher.regex(r'-?\d+(?:\.\d+)?[eE][+-]?\d+', tag: Tags.floatLiteral),
    Matcher.regex(r'-?\d+\.\d+', tag: Tags.floatLiteral),
    Matcher.regex('-?$_uint', tag: Tags.integerLiteral),
  ]);

  /// Text strings, such as `"text"`, and byte strings, such as `h'cafe'`.
  static final Matcher _strings = Matcher.options([
    // Text strings can't span lines, so an unclosed one ends with its line.
    _string('"', end: r'"|$', tag: Tags.doubleQuoteString),
    // Hex and Base64 strings can span lines, so an unclosed one
    // ends before a line that looks like a new rule or key.
    // Require space before `=`, since it can also be Base64 padding.
    _string(
      "'",
      begin: "(?:[hH]|[bB]64)'",
      end: "'|^(?=\\s*$_identifier(?:\\s*:|\\s+$_assignment))",
      tag: Tags.singleQuoteString,
    ),
    // Other byte strings can hold any text,
    // including lines that look like rules,
    // such as ABNF for the `.abnf` operator, so only a quote ends them.
    _string("'", tag: Tags.singleQuoteString),
  ]);

  /// A string delimited by [quote] and tagged as a whole with [tag].
  ///
  /// Pass [begin] or [end] to replace the pattern for that delimiter,
  /// such as to include a prefix or to recover from a missing quote.
  static Matcher _string(
    String quote, {
    String? begin,
    String? end,
    required Tag tag,
  }) => Matcher.wrapped(
    begin: Matcher.regex(begin ?? quote, tag: Tag('begin', parent: tag)),
    end: Matcher.regex(end ?? quote, tag: Tag('end', parent: tag)),
    content: Matcher.options([
      _escape,
      Matcher.regex('[^$quote\\\\]+|\\\\', tag: Tags.stringContent),
    ]),
    tag: tag,
  );

  /// An escape sequence in a string, such as `\n`, `\u00B0`, or `\u{1F321}`.
  ///
  /// This accepts `\'` in any string, although only byte strings allow it.
  static final Matcher _escape = Matcher.regex(
    r'''\\(?:["'\\/bfnrt]|u(?:[\da-fA-F]{4}|\{[\da-fA-F]+\}))''',
    tag: Tags.stringEscape,
  );
}
