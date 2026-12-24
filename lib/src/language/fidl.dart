import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';

/// Lexical highlighting for FIDL (Fuchsia Interface Definition Language).
///
/// FIDL has no reserved words, so the tokens next to a word such as `type`
/// help decide whether it's a keyword or a name.
@internal
final class FidlGrammar extends MatcherGrammar {
  const FidlGrammar();

  /// A single name, such as `io` or `Path` in `io.Path`.
  static const String _identifier = r'[a-zA-Z]\w*';

  /// The tag for constants, including `bits` and `enum` members.
  static const Tag _constant = Tag('constant', parent: Tags.specialIdentifier);

  @override
  List<Matcher> get matchers => [
    Matcher.regex(r'[{}()<>;]', tag: Tags.punctuation),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    Matcher.verbatim('.', tag: Tags.accessor),
    Matcher.regex(r'->|[=|]', tag: Tags.operator),
    Matcher.regex('@$_identifier', tag: Tags.annotation),
    _numbers,
    _string,
    // Four or more slashes mark a regular comment, often a section divider.
    Matcher.regex(r'///(?!/).*', tag: Tags.docComment),
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    _names,
  ];

  /// Keywords, types, and other names, with contextual uses tried first.
  static final Matcher _names = Matcher.options([
    // A library path can contain keywords, such as `service` in `a.service`.
    Matcher.regex(r'(?<=\.)[a-z]\w*|[a-z]\w*(?=\.)', tag: Tags.identifier),
    // A name after an ordinal is always a field, even if it's also a keyword,
    // such as `strict` in `1: strict bool;`.
    Matcher.regex('(?<=\\b\\d+\\s*:\\s*)$_identifier', tag: Tags.property),
    // An argument, such as `added=1`, follows `(` or `,` or starts a line.
    // Checking only for `=` would match the type in `const N uint32 = 1;`.
    Matcher.regex(r'(?<=^\s*|[(,]\s*)[a-z]\w*(?=\s*=)', tag: Tags.property),
    // A method can share its name with a keyword, such as `compose()`.
    // If the `(` is followed by a named argument,
    // the name is a versioned modifier instead, such as `strict(removed=12)`.
    Matcher.regex(
      '$_identifier(?=\\s*\\((?!\\s*\\w+\\s*=))',
      tag: Tags.function,
    ),

    for (final word in const ['library', 'using', 'as'])
      _declaration(word, Tags.identifier),
    // A declaration has `=` after its name, possibly on the next line.
    // Otherwise, the word is a field, such as `type` in `type table {`.
    for (final word in const ['type', 'alias'])
      _declaration(word, Tags.type, followedBy: r'\s*(?:=|$)'),
    _declaration('resource_definition', Tags.type),
    Matcher.keywords(['compose'], baseTag: Tags.declarationKeyword),
    // An error type follows a response's `)`, such as in `() error Error`.
    // Anywhere else, `error` is an ordinary name.
    Matcher.regex(
      r'(?<=\)\s*)error\b',
      tag: const Tag('error', parent: Tags.keyword),
    ),

    // Punctuation after a second name marks the first as a field,
    // such as in `const Kind;` or `resource open.Path;`.
    // The exceptions are `bits` and `enum`,
    // since a colon after them introduces their base type,
    // such as in `strict bits : uint16`.
    Matcher.regex(
      r'[a-z]\w*(?=\s+(?!bits\b|enum\b)\w+\s*[;.:<])',
      tag: Tags.property,
    ),
    _declaration('const', _constant),
    for (final word in const ['protocol', 'service'])
      _declaration(word, Tags.type),
    _modifiers,

    // Any other name before a type or an attribute is also a field,
    // such as `mode` in `mode strict enum {`.
    // Modifiers come first so `open protocol` keeps its keyword.
    Matcher.regex(r'[a-z]\w*(?=\s+[a-zA-Z@])', tag: Tags.property),
    _layoutKeywords,
    Matcher.keywords(['optional', 'nonzero'], baseTag: Tags.modifierKeyword),
    _builtInTypes,
    Matcher.regex(r'true\b', tag: Tags.trueLiteral),
    Matcher.regex(r'false\b', tag: Tags.falseLiteral),

    // By convention, constants and `bits` and `enum` members use all caps.
    Matcher.regex(r'[A-Z][A-Z0-9_]+\b', tag: _constant),
    // A single capital letter is a member if
    // it starts an assignment, such as `X = 0;`.
    // Otherwise it's more likely a type, such as `T` in `const N T = 1;`.
    Matcher.regex(r'(?<=^\s*|[{;]\s*)[A-Z](?=\s*=)', tag: _constant),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ]);

  /// The declaration keyword [word] and the name that follows it.
  ///
  /// The name is tagged with [nameTag] even if it's also a keyword,
  /// such as the first `struct` in `type struct = struct {};`.
  /// The pattern [followedBy] must match directly after the name.
  static Matcher _declaration(
    String word,
    Tag nameTag, {
    String followedBy = '',
  }) {
    final tag = Tag(word, parent: Tags.declarationKeyword);
    return Matcher.options([
      Matcher.capture(
        '($word)(\\s+)($_identifier)(?=$followedBy)',
        captures: [tag, Tags.whitespace, nameTag],
      ),
      // The name can also be on the next line.
      Matcher.regex('$word(?=\\s*\$)', tag: tag),
    ]);
  }

  /// Keywords that modify a protocol, method, event, or layout.
  static final Matcher _modifiers = Matcher.keywords([
    'ajar',
    'closed',
    'open',
    'flexible',
    'strict',
    'resource',
  ], baseTag: Tags.modifierKeyword);

  /// Keywords that introduce a layout or the `properties` of a resource.
  static final Matcher _layoutKeywords = Matcher.keywords([
    'bits',
    'enum',
    'properties',
    'struct',
    'table',
    'union',
  ], baseTag: Tags.declarationKeyword);

  /// Names of built-in types, including containers and protocol endpoints.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'array',
    'bool',
    'box',
    'byte',
    'client_end',
    'float32',
    'float64',
    'server_end',
    'string',
    'string_array',
    'vector',
    for (final width in const [8, 16, 32, 64]) ...['int$width', 'uint$width'],
  ]);

  /// Numeric literals, including the ordinals of `table` and `union` members.
  static final Matcher _numbers = Matcher.options([
    Matcher.regex(
      r'\d+(?=\s*:)',
      tag: const Tag('ordinal', parent: Tags.integerLiteral),
    ),
    // Match the exponent first so `1.25e-6` stays together.
    Matcher.regex(r'-?\d+(?:\.\d*)?[eE]-?\d+', tag: Tags.floatLiteral),
    Matcher.regex(r'-?\d+\.\d*', tag: Tags.floatLiteral),
    Matcher.regex(
      r'0[xX][\da-fA-F]+|0[bB][01]+|-?\d+',
      tag: Tags.integerLiteral,
    ),
  ]);

  /// A double-quoted string, including escapes such as `\n` and `\u{1F642}`.
  static final Matcher _string = Matcher.wrapped(
    begin: Matcher.verbatim(
      '"',
      tag: const Tag('begin', parent: Tags.doubleQuoteString),
    ),
    // An unfinished string ends with its line so the next line stays visible.
    end: Matcher.regex(
      r'"|$',
      tag: const Tag('end', parent: Tags.doubleQuoteString),
    ),
    content: Matcher.options([
      Matcher.regex(
        r'\\(?:["\\nrt]|u\{[\da-fA-F]{1,6}\})',
        tag: Tags.stringEscape,
      ),
      // A backslash that doesn't start a valid escape is ordinary content.
      Matcher.regex(r'[^"\\]+|\\', tag: Tags.stringContent),
    ]),
    tag: Tags.doubleQuoteString,
  );
}
