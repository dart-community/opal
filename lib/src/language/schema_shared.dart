import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';

/// Lexical rules shared by grammars for schema languages, such as Thrift.
@internal
abstract final class SchemaTokens {
  /// Tag for constants and enum values, such as `UNAVAILABLE`.
  static const Tag constant = Tag('constant', parent: Tags.specialIdentifier);

  /// A single name, such as `user_id` or `SearchRequest`.
  ///
  /// A dotted name, such as `jobs.v1.Job`, is made up of several of these.
  static const String identifier = r'[a-zA-Z_]\w*';

  /// The declaration [keyword] and the name it declares, such as `enum Color`.
  ///
  /// The name is tagged with [nameTag] regardless of its casing.
  /// If it doesn't match the pattern [name] or is on the next line,
  /// the keyword matches alone.
  static Matcher declaration(
    String keyword,
    Tag nameTag, {
    String name = identifier,
  }) {
    final tag = Tag(keyword, parent: Tags.declarationKeyword);
    final declaration = Matcher.options([
      Matcher.capture(
        '($keyword)(\\s+)($name)',
        captures: [tag, Tags.whitespace, nameTag],
      ),
      Matcher.verbatim(keyword, tag: tag),
    ]);
    // Checking for the keyword first rules out other names in one attempt.
    return Matcher.select('$keyword\\b', (_) => declaration);
  }

  /// A `namespace` declaration, such as `namespace MyGame.Sample`.
  ///
  /// Each part is an ordinary name, even if it's capitalized or a keyword.
  static final Matcher namespace = Matcher.wrapped(
    begin: Matcher.keywords(['namespace'], baseTag: Tags.declarationKeyword),
    // A missing `;` shouldn't extend the namespace onto the next line.
    end: Matcher.regex(r'(?=[^\w.*\s]|$)'),
    content: Matcher.options([
      Matcher.regex(identifier, tag: Tags.identifier),
      Matcher.verbatim('.', tag: Tags.accessor),
      // Only Thrift allows a wildcard scope, such as in `namespace * io`,
      // but a `*` has no other meaning in FlatBuffers.
      Matcher.verbatim('*', tag: Tags.operator),
    ]),
    literal: false,
  );

  /// A single hexadecimal digit of either case.
  static const String _hexDigit = r'[\da-fA-F]';

  /// Digits with a decimal point, such as `1.5`, `1.`, or `.5`.
  static const String _fraction = r'(?:\d+\.\d*|\.\d+)';

  /// A decimal exponent, such as `e10` or `E-5`.
  static const String _exponent = r'[eE][+-]?\d+';

  /// Optionally signed numbers, such as `42`, `0xFF`, or `-1.5e3`.
  ///
  /// Floats come first so an integer doesn't take their leading digits.
  ///
  /// The named values `inf` and `nan` aren't included,
  /// since each grammar has its own rules for them.
  static final Matcher numbers = Matcher.options([
    // Only Text Format allows an `f` suffix, such as in `1.5F` and `10f`,
    // but it has no other meaning in the schema languages.
    Matcher.regex(
      '[+-]?(?:$_fraction(?:$_exponent)?|\\d+$_exponent)(?:[fF]\\b)?',
      tag: Tags.floatLiteral,
    ),
    Matcher.regex(r'[+-]?\d+[fF]\b', tag: Tags.floatLiteral),
    Matcher.regex('[+-]?(?:0[xX]$_hexDigit+|\\d+)', tag: Tags.integerLiteral),
  ]);

  /// Single- and double-quoted strings, including their escape sequences.
  static final Matcher strings = Matcher.options([
    string('"', Tags.doubleQuoteString),
    string("'", Tags.singleQuoteString),
  ]);

  /// An escape sequence in a string,
  /// such as `\n`, `\213`, `\x1F`, or `\u00B0`.
  ///
  /// Any character can follow the backslash,
  /// so an escaped quote doesn't end the string.
  static final Matcher _escape = Matcher.regex(
    r'\\(?:[0-7]{1,3}|'
    '[xX]$_hexDigit{1,2}|u$_hexDigit{4}|U$_hexDigit{8}|.)',
    tag: Tags.stringEscape,
  );

  /// A string delimited by [quote], such as `"` or `'`.
  ///
  /// The whole string is tagged with [tag], including its quotes and escapes.
  static Matcher string(String quote, Tag tag) => Matcher.wrapped(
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

  /// A `/* ... */` comment ends at the first `*/` without nesting.
  static final Matcher blockComment = _blockComment(r'/\*', Tags.blockComment);

  /// A `/** ... */` comment that documents the declaration after it.
  ///
  /// Leave `/**/` to [blockComment] so its closing `*/` stays intact.
  static final Matcher docComment = _blockComment(
    r'/\*\*(?!/)',
    Tags.docComment,
  );

  static Matcher _blockComment(String opener, Tag tag) => Matcher.wrapped(
    begin: Matcher.regex(opener, tag: Tag('begin', parent: tag)),
    end: Matcher.verbatim('*/', tag: Tag('end', parent: tag)),
    content: Matcher.regex(
      r'(?:[^*]|\*(?!/))+',
      tag: Tag('content', parent: tag),
    ),
    tag: tag,
  );
}
