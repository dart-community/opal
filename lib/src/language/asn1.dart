import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting ASN.1 (Abstract Syntax Notation One),
/// a language for describing data independently of how it's encoded.
///
/// The syntax follows [ITU-T X.680][], along with the
/// information object classes of X.681 and parameterized types of X.683.
///
/// [ITU-T X.680]: https://www.itu.int/rec/T-REC-X.680/en
@internal
final class Asn1Grammar extends MatcherGrammar {
  const Asn1Grammar();

  /// The pattern for the rest of a name after its first letter.
  ///
  /// Each hyphen needs a letter or digit after it,
  /// so a name ends before the `--` of a comment, such as in `INTEGER--units`.
  static const String _nameTail = r'(?:-?[a-zA-Z0-9])*';

  /// The pattern for a name that starts with an uppercase letter,
  /// such as a type, a module, or one of the [_reserved] words.
  static const String _reference = '[A-Z]$_nameTail';

  /// The pattern for a name that starts with a lowercase letter,
  /// such as a value, a field, or an enumerator.
  static const String _value = '[a-z]$_nameTail';

  @override
  List<Matcher> get matchers => [_braces, _common];

  /// A braced list, such as the fields of a `SEQUENCE`
  /// or the components of an object identifier.
  ///
  /// A name before a type is a field here, such as `title UTF8String`.
  /// Outside of a list, the same syntax declares a value,
  /// so [_common] tags the name as a constant.
  static final Matcher _braces = Matcher.wrapped(
    begin: Matcher.verbatim('{', tag: Tags.punctuation),
    // A list can't contain an assignment, so a `::=` means the `}` is missing.
    end: Matcher.regex(r'\}|(?=::=)', tag: Tags.punctuation),
    nestable: true,
    literal: false,
    content: Matcher.options([
      // An unindented assignment likely follows a missing `}`,
      // so the name that starts it is a constant instead of a field.
      // Check for `::=` first to avoid rescanning every suffix of a long name.
      Matcher.regex('^(?=[\\w. \\t-]*::=)$_value', tag: SchemaTokens.constant),
      // The first name in an object identifier isn't a field,
      // such as in `{ id-shows 14 }` or `{ iso member-body(2) }`.
      // Recognize the identifier by its contents,
      // since its type and `::=` can be on an earlier line.
      Matcher.regex(
        '(?<=\\{\\s*)$_value(?=(?:\\s+\\d+)+\\s*\\}|\\s+$_value\\s*\\()',
        tag: SchemaTokens.constant,
      ),
      // A field's name comes before its type, tag, or value.
      // A name before a parenthesis, after another word, or in a constraint
      // is a constant, such as `cut(0)` or `max` in `(0..max EXCEPT 5)`.
      Matcher.regex(
        '(?<![\\w(|.)]\\s*)$_value'
        r'''(?=\s+[a-zA-Z]|\s*[\[{"']|\s+-?\d)''',
        tag: Tags.property,
      ),
      _common,
    ]),
  );

  /// The rules that apply both at the top level and inside [_braces].
  ///
  /// Names come before symbols because they're the most common tokens.
  static final Matcher _common = Matcher.options([
    // `NULL` is a type unless it's a default, the value of a `CHOICE`,
    // or assigned to a name, such as in `absent NoData ::= NULL`.
    // Look for the word first to avoid checking the context of every token.
    Matcher.regex(
      r'(?=NULL\b(?!-\w))'
      r'(?<=\b[a-z][\w-]*\s+[\w.-]+\s*::=\s*|\bDEFAULT\s+|:\s*)NULL',
      tag: Tags.nullLiteral,
    ),
    // Look up the whole name so `INTEGER-List` isn't split after `INTEGER`.
    Matcher.select(_reference, (match) {
      final name = match[0]!;
      final tag = _reserved[name];
      return tag == null ? _typeOrModule : Matcher.verbatim(name, tag: tag);
    }),
    // The selected alternative of a `CHOICE`,
    // such as `caption` in `caption : "Sunrise"`.
    Matcher.regex('$_value(?=\\s*:(?!:))', tag: Tags.property),
    // Any other lowercase name is a value, such as an enumerator,
    // a named bit, or a component of an object identifier.
    Matcher.regex(_value, tag: SchemaTokens.constant),

    // Keep a banner that fills its line together,
    // such as `-----`, `---- Types ----`, or `-- Types -----`.
    Matcher.regex(r'(?<=^\s*)--.*---(?=\s*$)', tag: Tags.lineComment),
    // Stop at the next `--` so `-- degrees ---5` leaves the sign on `-5`.
    Matcher.regex(r'--.*?(?:--|$)', tag: Tags.lineComment),
    _blockComment,
    // A character string can contain any text, even a line that looks like
    // an assignment, so an unfinished one continues to the next quote.
    _string(
      '"',
      Tags.doubleQuoteString,
      end: '"(?!")',
      escape: Matcher.verbatim('""', tag: Tags.stringEscape),
    ),
    // Only hex digits and whitespace can come before the closing quote
    // of a string such as `'0110'B` or `'CA FE'H`.
    // A later line with anything else there means the quote is missing.
    _string(
      "'",
      Tags.singleQuoteString,
      end: r"'[BH]?|^(?=[^']*[^\s\da-fA-F'])",
    ),
    // Check for tags, such as `[0]` or `[APPLICATION 3]`,
    // before matching brackets on their own.
    Matcher.regex(
      r'\[\s*(?:(?:APPLICATION|PRIVATE|UNIVERSAL)\s+)?'
      '(?:\\d+|$_value)\\s*\\]',
      tag: Tags.annotation,
    ),
    Matcher.regex(r'\[\[|\]\]|[}()\[\];]', tag: Tags.punctuation),
    // Check for an exponent first so `1.25E-3` isn't split after `1.25`.
    Matcher.regex(r'-?\d+(?:\.\d*)?[eE][+-]?\d+', tag: Tags.floatLiteral),
    // A real number can end with its dot, but `1..MAX` is a range.
    Matcher.regex(r'-?\d+\.(?!\.)\d*', tag: Tags.floatLiteral),
    Matcher.regex(r'-?\d+', tag: Tags.integerLiteral),
    // Operators come after numbers so `-5` keeps its sign.
    Matcher.regex(r'::=|\.\.\.?|[-+|^!<>@]', tag: Tags.operator),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    Matcher.verbatim('.', tag: Tags.accessor),
    // A field of an information object class, such as `&id` or `&Type`.
    Matcher.regex('&[a-zA-Z]$_nameTail', tag: Tags.property),
  ]);

  /// A [_reference] that isn't one of the [_reserved] words.
  ///
  /// It's a module if it comes after `FROM`, before `DEFINITIONS`,
  /// or before a dot and another name, such as in `Inventory.Location`.
  ///
  /// A module's header can wrap before `DEFINITIONS`,
  /// so an unindented name is also a module if
  /// it's alone on its line or before an object identifier.
  /// A parameterized type, such as `SIGNED { Certificate }`, is still a type.
  static final Matcher _typeOrModule = Matcher.options([
    Matcher.regex(
      '(?<=\\bFROM\\s+)$_reference|'
      '$_reference(?=\\s+DEFINITIONS\\b|\\.[a-zA-Z])|'
      '^$_reference(?=\\s*(?:\\{\\s*(?:[a-z\\d]|\$)|\$))',
      tag: const Tag('module', parent: Tags.identifier),
    ),
    Matcher.regex(_reference, tag: Tags.type),
  ]);

  /// The tags for reserved words, such as `SEQUENCE` and `OPTIONAL`.
  ///
  /// The words of a multiword type, such as `OCTET STRING`,
  /// have separate entries because a line break can come between them.
  ///
  /// The current standard no longer includes `ANY` and `DEFINED`,
  /// but older modules use them, such as in `ANY DEFINED BY algorithm`.
  static final Map<String, Tag> _reserved = {
    for (final word in const [
      'DEFINITIONS',
      'BEGIN',
      'CLASS',
      'END',
      'EXPORTS',
      'IMPORTS',
    ])
      word: Tag(word, parent: Tags.declarationKeyword),
    for (final word in const [
      'APPLICATION',
      'AUTOMATIC',
      'DEFAULT',
      'EXPLICIT',
      'EXTENSIBILITY',
      'IMPLICIT',
      'IMPLIED',
      'OPTIONAL',
      'PRIVATE',
      'TAGS',
      'UNIQUE',
      'UNIVERSAL',
    ])
      word: Tag(word, parent: Tags.modifierKeyword),
    for (final word in const [
      'ABSENT',
      'ALL',
      'BY',
      'COMPONENT',
      'COMPONENTS',
      'CONSTRAINED',
      'CONTAINING',
      'DEFINED',
      'ENCODED',
      'EXCEPT',
      'FROM',
      'INCLUDES',
      'INSTANCE',
      'INTERSECTION',
      'MAX',
      'MIN',
      'OF',
      'PATTERN',
      'PRESENT',
      'SETTINGS',
      'SIZE',
      'SYNTAX',
      'UNION',
      'WITH',
    ])
      word: Tag(word, parent: Tags.keyword),
    for (final word in const [
      'ABSTRACT-SYNTAX',
      'ANY',
      'BIT',
      'BMPString',
      'BOOLEAN',
      'CHARACTER',
      'CHOICE',
      'DATE',
      'DATE-TIME',
      'DURATION',
      'EMBEDDED',
      'ENUMERATED',
      'EXTERNAL',
      'GeneralizedTime',
      'GeneralString',
      'GraphicString',
      'IA5String',
      'IDENTIFIER',
      'INTEGER',
      'ISO646String',
      'NULL',
      'NumericString',
      'OBJECT',
      'ObjectDescriptor',
      'OCTET',
      'OID-IRI',
      'PDV',
      'PrintableString',
      'REAL',
      'RELATIVE-OID',
      'RELATIVE-OID-IRI',
      'SEQUENCE',
      'SET',
      'STRING',
      'T61String',
      'TeletexString',
      'TIME',
      'TIME-OF-DAY',
      'TYPE-IDENTIFIER',
      'UniversalString',
      'UTCTime',
      'UTF8String',
      'VideotexString',
      'VisibleString',
    ])
      word: Tags.builtInType,
    'TRUE': Tags.trueLiteral,
    'FALSE': Tags.falseLiteral,
    'PLUS-INFINITY': Tags.floatLiteral,
    'MINUS-INFINITY': Tags.floatLiteral,
    'NOT-A-NUMBER': Tags.floatLiteral,
  };

  /// A `/* ... */` comment, which can contain other block comments.
  ///
  /// Unlike in [SchemaTokens.blockComment],
  /// each nested `/*` needs its own `*/`.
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
      r'(?:[^*/]|\*(?!/)|/(?!\*))+',
      tag: const Tag('content', parent: Tags.blockComment),
    ),
    nestable: true,
    tag: Tags.blockComment,
  );

  /// A string that starts with [quote] and can span multiple lines.
  ///
  /// The [end] pattern matches the closing delimiter.
  /// It can also match the start of a line to recover from a missing one.
  /// The whole string is tagged with [tag], including any [escape] sequences.
  static Matcher _string(
    String quote,
    Tag tag, {
    required String end,
    Matcher? escape,
  }) => Matcher.wrapped(
    begin: Matcher.verbatim(quote, tag: Tag('begin', parent: tag)),
    end: Matcher.regex(end, tag: Tag('end', parent: tag)),
    content: Matcher.options([
      ?escape,
      Matcher.regex('[^$quote]+', tag: Tags.stringContent),
    ]),
    tag: tag,
  );
}
