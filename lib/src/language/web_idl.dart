import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting Web IDL,
/// the language that web standards use to define their APIs.
///
/// The syntax follows the [Web IDL Standard](https://webidl.spec.whatwg.org/).
@internal
final class WebIdlGrammar extends MatcherGrammar {
  const WebIdlGrammar();

  /// The pattern for a name, such as `EventTarget` or `margin-top`.
  ///
  /// A leading underscore lets a name reuse a keyword, such as `_interface`.
  static const String _identifier = r'[_-]?[a-zA-Z][\w-]*';

  /// The pattern for the start of a hyphenated name,
  /// such as `long-` in `long-poll`.
  ///
  /// The rules for keywords and built-in types end a word at a hyphen,
  /// so names that start like this are matched first.
  static const String _hyphenated = r'[a-zA-Z]\w*-';

  @override
  List<Matcher> get matchers => [
    _parentheses,
    // An attribute name can look like a keyword or a type.
    // Require a semicolon so `long` in `attribute unsigned long id;`
    // keeps its type tag.
    Matcher.regex(
      '(?<=\\battribute\\s+[\\w-]+\\??\\s+)$_identifier(?=\\s*;)',
      tag: Tags.property,
    ),
    Matcher.select(_hyphenated, (_) => _name),
    _common,
    // A `)` or `]` can be left over if its list was ended early.
    Matcher.regex(r'[;)\]]', tag: Tags.punctuation),
    // An operation can also be named `includes`,
    // so check for its arguments before matching the keyword.
    Matcher.regex(r'includes(?=\s*\()', tag: Tags.function),
    Matcher.regex(r'constructor\b', tag: Tags.constructor),
    Matcher.keywords([
      'interface',
      'mixin',
      'includes',
      'namespace',
      'dictionary',
      'callback',
      'typedef',
      'enum',
      'const',
      'attribute',
      'iterable',
      'async_iterable',
      'maplike',
      'setlike',
    ], baseTag: Tags.declarationKeyword),
    Matcher.keywords([
      'partial',
      'static',
      'readonly',
      'inherit',
      'required',
      'getter',
      'setter',
      'deleter',
      'stringifier',
    ], baseTag: Tags.modifierKeyword),
    _name,
  ];

  /// A name outside [_parentheses].
  static final Matcher _name = Matcher.options([
    // Match the name and return type of a callback, such as `A = B (`,
    // and the type of an unnamed getter, such as `getter A (`,
    // before the next rules take them as constants or operations.
    Matcher.regex(
      '(?<=\\b(?:callback|getter)\\s+|=\\s*)$_identifier',
      tag: Tags.type,
    ),
    // Operations such as `Hz` and constants such as `OPEN` can look like types,
    // so check for the punctuation after them first.
    Matcher.regex('$_identifier(?=\\s*\\()', tag: Tags.function),
    Matcher.regex(r'[A-Z][\w-]*(?=\s*=)', tag: SchemaTokens.constant),
    _namedType,
    Matcher.regex('$_identifier(?=\\s*[;=])', tag: Tags.property),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ]);

  /// An argument list or a union type, such as `(Node or DOMString)`.
  ///
  /// Most keywords aren't matched here,
  /// since they can be parameter names, such as `callback`.
  static final Matcher _parentheses = Matcher.wrapped(
    begin: Matcher.verbatim('(', tag: Tags.punctuation),
    // If the `)` is missing, stop at `;` so the next member stays visible.
    end: Matcher.regex(r'\)|(?=;)', tag: Tags.punctuation),
    nestable: true,
    literal: false,
    content: Matcher.options([
      Matcher.select(_hyphenated, (_) => _typeOrParameter),
      _common,
      Matcher.keywords(['optional'], baseTag: Tags.modifierKeyword),
      Matcher.regex(r'or\b', tag: Tags.operator),
      _typeOrParameter,
    ]),
  );

  /// A name inside [_parentheses].
  ///
  /// If it's capitalized, it's likely a type. Otherwise, it's a parameter.
  static final Matcher _typeOrParameter = Matcher.options([
    _namedType,
    Matcher.regex(_identifier, tag: Tags.parameter),
  ]);

  /// A capitalized name, which is a type by convention, such as `EventTarget`.
  static final Matcher _namedType = Matcher.regex(
    r'[A-Z][\w-]*',
    tag: Tags.type,
  );

  /// The tokens that can appear both inside and outside [_parentheses].
  static final Matcher _common = Matcher.options([
    _extendedAttributes,
    Matcher.regex(r'[{}<>]', tag: Tags.punctuation),
    Matcher.regex(r'\.\.\.|\?', tag: Tags.operator),
    _values,
    // After `=`, `undefined` is a default value unless a `(` follows it,
    // which makes it the return type of a callback.
    Matcher.regex(
      r'(?<==\s*)undefined\b(?!\s*\()',
      tag: const Tag('undefined', parent: Tags.literal),
    ),
    _builtInTypes,
  ]);

  /// The pattern for where a list of
  /// [_extendedAttributes] or [_attributeValues] ends if it's unclosed.
  ///
  /// Besides certain punctuation,
  /// this matches before a line that starts like a member,
  /// such as `readonly attribute` or `Promise<Blob>`.
  /// Lines within a list rarely do, since punctuation separates its names.
  static const String _listEnd = r'(?=[;{}\[]|^\s*\w+(?:\s+\w|\s*[<(?]))';

  /// A list of extended attributes, such as `[Exposed=Window, SecureContext]`.
  static final Matcher _extendedAttributes = Matcher.wrapped(
    begin: Matcher.verbatim('[', tag: Tags.punctuation),
    end: Matcher.regex('\\]|$_listEnd', tag: Tags.punctuation),
    literal: false,
    content: Matcher.options([
      _values,
      _attributeValues,
      Matcher.regex('(?<==\\s*)$_identifier', tag: Tags.identifier),
      Matcher.regex(_identifier, tag: Tags.annotation),
    ]),
  );

  /// The parenthesized values of an extended attribute,
  /// such as `(Window,Worker)` in `[Exposed=(Window,Worker)]`.
  ///
  /// Matching these separately from [_extendedAttributes] keeps
  /// names after a comma from being tagged as attributes.
  static final Matcher _attributeValues = Matcher.wrapped(
    begin: Matcher.verbatim('(', tag: Tags.punctuation),
    end: Matcher.regex('\\)|(?=\\])|$_listEnd', tag: Tags.punctuation),
    literal: false,
    content: Matcher.options([
      _values,
      Matcher.regex(_identifier, tag: Tags.identifier),
    ]),
  );

  /// The literals, comments, separators, and operators that
  /// can appear anywhere, including in [_extendedAttributes].
  static final Matcher _values = Matcher.options([
    Matcher.regex(r'[,:]', tag: Tags.separator),
    Matcher.regex(r'[=*]', tag: Tags.operator),
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    SchemaTokens.blockComment,
    SchemaTokens.numbers,
    Matcher.regex(r'(?:-?Infinity|NaN)\b', tag: Tags.floatLiteral),
    SchemaTokens.booleans,
    Matcher.regex(r'null\b', tag: Tags.nullLiteral),
    _string,
  ]);

  /// A double-quoted string, such as `"auto"`.
  ///
  /// Web IDL has no escape sequences, so a backslash is ordinary text.
  static final Matcher _string = Matcher.wrapped(
    begin: Matcher.verbatim(
      '"',
      tag: const Tag('begin', parent: Tags.doubleQuoteString),
    ),
    // An unclosed string ends with its line so the next member stays visible.
    end: Matcher.regex(
      r'"|$',
      tag: const Tag('end', parent: Tags.doubleQuoteString),
    ),
    content: Matcher.regex(r'[^"]+', tag: Tags.stringContent),
    tag: Tags.doubleQuoteString,
  );

  /// The names of built-in types, such as `DOMString` and `sequence`.
  ///
  /// Types of multiple words, such as `unsigned long long`,
  /// are matched one word at a time.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'any',
    'undefined',
    'boolean',
    'byte',
    'octet',
    'unsigned',
    'short',
    'long',
    'unrestricted',
    'float',
    'double',
    'bigint',
    'DOMString',
    'ByteString',
    'USVString',
    'object',
    'symbol',
    'Promise',
    'sequence',
    'async_sequence',
    'record',
    'FrozenArray',
    'ObservableArray',
    'ArrayBuffer',
    'SharedArrayBuffer',
    'DataView',
    for (final width in const [8, 16, 32]) ...[
      'Int${width}Array',
      'Uint${width}Array',
    ],
    'Uint8ClampedArray',
    'BigInt64Array',
    'BigUint64Array',
    for (final width in const [16, 32, 64]) 'Float${width}Array',
  ]);
}
