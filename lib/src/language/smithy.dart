import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting Smithy IDL,
/// which models services and the shapes of their data.
///
/// The syntax follows the [Smithy IDL specification][],
/// including the additions in version 2.1.
///
/// [Smithy IDL specification]: https://smithy.io/2.0/spec/idl.html
@internal
final class SmithyGrammar extends MatcherGrammar {
  const SmithyGrammar();

  /// The pattern for a single name, such as `City` in `example.weather#City`.
  static const String _identifier = SchemaTokens.identifier;

  /// The keywords that declare a shape, such as `structure` and `string`.
  ///
  /// Besides matching declarations,
  /// [_string] uses these to recover from an unfinished text block.
  static const List<String> _shapes = [
    'blob',
    'boolean',
    'string',
    'byte',
    'short',
    'integer',
    'long',
    'float',
    'double',
    'bigInteger',
    'bigDecimal',
    'timestamp',
    'document',
    'enum',
    'intEnum',
    'list',
    'set',
    'map',
    'structure',
    'union',
    'service',
    'operation',
    'resource',
  ];

  @override
  List<Matcher> get matchers => [
    Matcher.regex(r'///.*', tag: Tags.docComment),
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    Matcher.regex(r'[{}()\[\]]', tag: Tags.punctuation),
    Matcher.regex(r':?=', tag: Tags.operator),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    // The colon distinguishes a control statement, such as `$version: "2"`,
    // from an elided member, such as `$name`.
    Matcher.regex(r'\$\w+(?=\s*:)', tag: Tags.preprocessorDirective),
    Matcher.regex(r'@[\w.]+(?:#\w+)?', tag: Tags.annotation),
    Matcher.select(r'["#]', (_) => _strings),
    // Check for a member's index, such as in `1. name: String`,
    // before numbers so that `1.` isn't matched as a float.
    Matcher.capture(
      r'([1-9]\d*)(\.)(?=[\s$a-zA-Z_])',
      captures: [
        const Tag('index', parent: Tags.integerLiteral),
        Tags.punctuation,
      ],
    ),
    SchemaTokens.numbers,
    Matcher.regex(r'[.#$]', tag: Tags.accessor),
    _names,
  ];

  /// The rules for names, keywords, and literals such as `true`.
  ///
  /// Rules that check a name's neighbors come before the keywords,
  /// since members and shapes can share their names with them.
  static final Matcher _names = Matcher.options([
    // Both `City$name` and the elided member `$name` refer to a member.
    Matcher.regex(r'(?<=\$)\w+', tag: Tags.property),
    Matcher.regex('$_identifier(?=[.#])', tag: Tags.identifier),
    // After a `#`, a name is always a type, such as `City` in `example#City`.
    Matcher.select(r'(?<=#)\w', (_) => _typeName),
    // After `:` or `[`, a brace can open a map such as `{SKU: Product}`.
    // If the value is a literal, it's an object, such as `{ Name: "Oslo" }`.
    Matcher.select(
      r'(?<=[:\[]\s*\{\s*)[A-Z]\w*'
      r'(?=\s*:\s*(?!(?:true|false|null)\b)[a-zA-Z_\[{])',
      (_) => _typeName,
    ),
    // A member can share its name with a keyword or built-in type,
    // such as `list: ListCities` or `Timestamp: Timestamp`.
    Matcher.regex('$_identifier(?=\\s*:)', tag: Tags.property),
    _builtInTypes,
    // The shape in `apply audited @private` or `audited$name` is a type,
    // even if it's lowercase.
    Matcher.regex(r'(?<=\bapply\s+)\w+|\w+(?=\$)', tag: Tags.type),
    SchemaTokens.namespace,
    SchemaTokens.declaration('metadata', Tags.property),
    Matcher.keywords(['use', 'apply'], baseTag: Tags.declarationKeyword),
    Matcher.keywords(['for', 'with'], baseTag: Tags.modifierKeyword),
    for (final shape in _shapes) SchemaTokens.declaration(shape, Tags.type),
    Matcher.regex(r'true\b', tag: Tags.trueLiteral),
    Matcher.regex(r'false\b', tag: Tags.falseLiteral),
    Matcher.regex(r'null\b', tag: Tags.nullLiteral),
    // A name in all caps is a constant, such as an enum member,
    // unless it's directly after `:` or `[`, as in `id: SKU` or `ids: [SKU]`.
    Matcher.regex(
      r'(?<![:\[]\s*)[A-Z][A-Z0-9_]+\b',
      tag: SchemaTokens.constant,
    ),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ]);

  /// A name that its position identifies as a type,
  /// such as `City` in `example#City` or `Region` in `{Region: City}`.
  ///
  /// The names in [_builtInTypes] keep their more specific tag.
  static final Matcher _typeName = Matcher.options([
    _builtInTypes,
    Matcher.regex(r'\w+', tag: Tags.type),
  ]);

  /// The names of types in Smithy's prelude,
  /// such as `String`, `Integer`, and `PrimitiveInteger`.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'Blob',
    'String',
    'BigInteger',
    'BigDecimal',
    'Timestamp',
    'Document',
    'Unit',
    for (final type in const [
      'Boolean',
      'Byte',
      'Short',
      'Integer',
      'Long',
      'Float',
      'Double',
    ]) ...[type, 'Primitive$type'],
  ]);

  /// Strings and text blocks, including tagged ones such as `#hex "ff 00"`.
  static final Matcher _strings = Matcher.options([
    _taggedString('#re', _quoted()),
    _taggedString('#b', _quoted(escape: SchemaTokens.escape)),
    _taggedString('#hex', _quoted(hex: true)),
    _taggedString('#timestamp', _quoted()),
    _quoted(escape: SchemaTokens.escape),
  ]);

  /// A [string] with a [prefix] that determines how its content is read,
  /// such as `#re` in `#re "^[a-z]+$"`.
  static Matcher _taggedString(String prefix, Matcher string) =>
      Matcher.wrapped(
        // A `#` after a name is part of a shape ID, such as `example#hex`.
        begin: Matcher.regex('(?<!\\w)$prefix(?=\\s*")', tag: Tags.metadata),
        end: string,
      );

  /// A text block or single-line string.
  ///
  /// Both forms pass [escape] and [hex] to [_string].
  static Matcher _quoted({Matcher? escape, bool hex = false}) =>
      Matcher.options([
        // Try `"""` first so it isn't matched as an empty string.
        _string(block: true, escape: escape, hex: hex),
        _string(block: false, escape: escape, hex: hex),
      ]);

  /// A text block if [block] is true, otherwise a single-line string.
  ///
  /// If [escape] is omitted, backslashes are ordinary content.
  /// If [hex] is true, a `#` starts a comment, such as in `"01 00 # version"`.
  static Matcher _string({
    required bool block,
    Matcher? escape,
    bool hex = false,
  }) {
    final tag = block ? Tags.tripleQuoteString : Tags.doubleQuoteString;
    final quote = block ? '"""' : '"';
    return Matcher.wrapped(
      // A text block can't have content on the same line as its opening quotes.
      begin: Matcher.regex(
        block ? r'"""(?=\s*$)' : '"',
        tag: Tag('begin', parent: tag),
      ),
      // An unfinished string ends with its line,
      // and an unfinished text block ends before the next shape declaration.
      // Prose such as `list of products` or `operation GetCity returns`
      // can look similar, so require a capitalized name that
      // either ends the line or is on a line that ends with a bracket.
      end: Matcher.regex(
        block
            ? '"""|^(?=(?:${_shapes.join('|')})\\s+'
                  '[A-Z](?:\\w*|.*[{}\\]])\\s*\$)'
            : r'"|$',
        tag: Tag('end', parent: tag),
      ),
      content: Matcher.options([
        ?escape,
        if (hex) Matcher.regex('#(?:(?!$quote).)*', tag: Tags.lineComment),
        // Keep a backslash with the character after it so that
        // an escaped quote doesn't end the string, even without `escape`.
        Matcher.regex(
          hex ? r'[^"#\\]+|\\.?|"' : r'[^"\\]+|\\.?|"',
          tag: Tags.stringContent,
        ),
      ]),
      tag: tag,
    );
  }
}
