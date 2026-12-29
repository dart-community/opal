import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting Mojom, the language that
/// Chromium uses to define its Mojo IPC interfaces.
///
/// The syntax follows the [Mojom language reference][].
///
/// [Mojom language reference]:
///   https://chromium.googlesource.com/chromium/src/+/HEAD/mojo/public/tools/bindings/README.md
@internal
final class MojomGrammar extends MatcherGrammar {
  const MojomGrammar();

  /// The pattern for a single name, such as `Url` in `url.mojom.Url`.
  static const String _identifier = SchemaTokens.identifier;

  @override
  List<Matcher> get matchers => [
    _parameters,
    _attributes,
    SchemaTokens.declaration('module', Tags.identifier),
    for (final keyword in const ['interface', 'struct', 'union', 'enum'])
      SchemaTokens.declaration(keyword, Tags.type),
    Matcher.keywords(['import', 'const'], baseTag: Tags.declarationKeyword),
    // A constant in a `feature` can have a lowercase name,
    // such as `const bool default_state = true;`.
    Matcher.regex(r'(?<=\bconst\s+[\w.]+\s+)\w+', tag: SchemaTokens.constant),
    _common,
    // A field can share its name with a built-in type or `feature`,
    // so check for one before matching those.
    Matcher.regex('$_identifier(?=\\s*[@;=])', tag: Tags.property),
    _builtInTypes,
    SchemaTokens.declaration('feature', SchemaTokens.constant),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ];

  /// The parenthesized parameters of a method's request or response.
  ///
  /// Names that no other rule matches are parameters.
  static final Matcher _parameters = Matcher.wrapped(
    begin: Matcher.verbatim('(', tag: Tags.punctuation),
    // If the `)` is missing, end before the response or the next method.
    end: Matcher.regex(r'\)|(?==>|[;{}(])', tag: Tags.punctuation),
    literal: false,
    content: Matcher.options([
      _attributes,
      // A name after a type is a parameter, even if it's also a built-in type,
      // such as `string` in `StyledText? string`.
      Matcher.regex('(?<=[\\w>?]\\s+)$_identifier', tag: Tags.parameter),
      _common,
      _builtInTypes,
      Matcher.regex(_identifier, tag: Tags.parameter),
    ]),
  );

  /// A bracketed list of attributes, such as `[Sync, MinVersion=2]`.
  static final Matcher _attributes = Matcher.wrapped(
    begin: Matcher.verbatim('[', tag: Tags.punctuation),
    // If the `]` is missing, end before the next declaration,
    // such as `string? author`, `array<uint8> bytes`, or `Save@1(`.
    end: Matcher.regex(
      r'\]|(?=[;{}()\[]|\w+\b\s*[\w?<(@])',
      tag: Tags.punctuation,
    ),
    literal: false,
    content: Matcher.options([
      // Attribute names are capitalized by convention.
      // After an operator or dot, a capitalized name is part of a value,
      // such as `Context` in `RequireContext=Context.kBrowser`.
      Matcher.regex(r'(?<![=|&.]\s*)[A-Z]\w*', tag: Tags.annotation),
      _common,
      Matcher.regex(_identifier, tag: Tags.identifier),
    ]),
  );

  /// The rules that apply at the top level and
  /// inside of [_parameters] and [_attributes].
  ///
  /// Each of those has its own rules for the names that these don't match.
  static final Matcher _common = Matcher.options([
    Matcher.regex(r'[;{})\]<>]', tag: Tags.punctuation),
    Matcher.regex(
      r'@\d+\b',
      tag: const Tag('ordinal', parent: Tags.integerLiteral),
    ),
    // A method can have an ordinal before its `(`, such as `Read@2(`.
    Matcher.regex('$_identifier(?=\\s*(?:@\\d+\\s*)?\\()', tag: Tags.function),
    // A handle's kind, such as `platform` in `handle<platform>`,
    // is an ordinary name anywhere else.
    Matcher.regex(r'(?<=\bhandle\s*<\s*)\w+', tag: Tags.builtInType),
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    SchemaTokens.blockComment,
    SchemaTokens.string('"', Tags.doubleQuoteString),
    // Numbers come before dots and operators so `-.5` stays together.
    SchemaTokens.numbers,
    Matcher.regex(
      r'(?:float|double)\.(?:INFINITY|NEGATIVE_INFINITY|NAN)\b',
      tag: Tags.floatLiteral,
    ),
    Matcher.regex(r'true\b', tag: Tags.trueLiteral),
    Matcher.regex(r'false\b', tag: Tags.falseLiteral),
    Matcher.keywords(['default'], baseTag: Tags.literal),
    Matcher.verbatim('.', tag: Tags.accessor),
    Matcher.verbatim(',', tag: Tags.separator),
    Matcher.regex(r'=>|[=?|&+-]', tag: Tags.operator),

    // By convention, constants and enum values have a `k` prefix,
    // such as `kReady` or `k1_5Mbps`.
    // Without a capital letter, a name such as `k1` is more likely a field.
    Matcher.regex(r'k[\d_]*[A-Z]\w*', tag: SchemaTokens.constant),
    // Without this, `url` in `url.mojom.Url target`
    // would look like a parameter.
    Matcher.regex(r'[a-z_]\w*(?=\.)|(?<=\.)[a-z_]\w*', tag: Tags.identifier),
    // A type can be in all caps like an enum value,
    // such as `UUID` in `UUID id` or `map<UUID, URL>`.
    Matcher.regex(
      r'(?<=<\s*)[A-Z]\w*|[A-Z]\w*(?=\s+\w|[.?>])',
      tag: Tags.type,
    ),
    Matcher.regex(r'[A-Z][A-Z0-9_]*\b', tag: SchemaTokens.constant),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
  ]);

  /// The names of built-in types, such as `int32`, `map`, and `pending_remote`.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'bool',
    for (final width in const [8, 16, 32, 64]) ...['int$width', 'uint$width'],
    'float',
    'double',
    'string',
    'array',
    'map',
    'hash_map',
    'handle',
    'result',
    'pending_remote',
    'pending_receiver',
    'pending_associated_remote',
    'pending_associated_receiver',
  ]);
}
