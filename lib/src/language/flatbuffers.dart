import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting FlatBuffers schemas (`.fbs`).
@internal
final class FlatBuffersGrammar extends MatcherGrammar {
  const FlatBuffersGrammar();

  /// The pattern for a single name, such as `Monster` or `hit_points`.
  static const String _identifier = SchemaTokens.identifier;

  /// The top-level matchers, in the order they're tried.
  ///
  /// Names identified by their position come before keywords,
  /// since any keyword can also be a name, such as a field named `table`.
  @override
  List<Matcher> get matchers => [
    _attributes,
    Matcher.regex(r'[{})\[\];]', tag: Tags.punctuation),
    // Only the last part of a qualified name, such as `MyGame.Monster`,
    // refers to the type.
    Matcher.regex('$_identifier(?=\\.)', tag: Tags.identifier),
    Matcher.regex('(?<=\\.)$_identifier', tag: Tags.type),
    // A field can share its name with a keyword or literal, such as `table`.
    // A colon before a number follows an array's type instead,
    // such as in `[float:3]`.
    Matcher.regex('$_identifier(?=\\s*:(?!\\s*\\d))', tag: Tags.property),
    _common,
    // A default can share its name with a keyword or type, such as `= table`.
    Matcher.regex(r'(?<==\s*)\w+', tag: SchemaTokens.constant),
    _builtInTypes,
    // Any other name in the position of a type is one, even if it's lowercase.
    Matcher.regex(r'(?<=[:(\[]\s*|\broot_type\s+)\w+', tag: Tags.type),
    // Types and defaults before attributes are matched above,
    // so any other name before a `(` is a method.
    _method,
    _namespace,
    _enum,
    _union,
    SchemaTokens.declaration('attribute', Tags.annotation),
    for (final keyword in const ['table', 'struct', 'rpc_service'])
      SchemaTokens.declaration(keyword, Tags.type),
    Matcher.keywords([
      'file_extension',
      'file_identifier',
      'include',
      'root_type',
    ], baseTag: Tags.declarationKeyword),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ];

  /// The name of an RPC method and the `(` before its request type.
  ///
  /// Including the `(` keeps [_attributes] from matching the request,
  /// even in a partial signature such as `Save(Draft`.
  static final Matcher _method = Matcher.wrapped(
    begin: Matcher.regex('$_identifier(?=\\s*\\()', tag: Tags.function),
    end: Matcher.verbatim('(', tag: Tags.punctuation),
  );

  /// A `namespace` declaration, such as `namespace MyGame.Sample`.
  ///
  /// Each part is an ordinary name, even if it's capitalized or a keyword.
  static final Matcher _namespace = Matcher.wrapped(
    begin: Matcher.keywords(['namespace'], baseTag: Tags.declarationKeyword),
    // A missing `;` shouldn't extend the namespace onto the next line.
    end: Matcher.regex(r'(?=[^\w.\s]|$)'),
    content: Matcher.options([
      Matcher.regex(_identifier, tag: Tags.identifier),
      Matcher.verbatim('.', tag: Tags.accessor),
    ]),
    literal: false,
  );

  /// An `enum` declaration, such as `enum Color:byte { Red, Green }`.
  ///
  /// Its values are constants, even if they're capitalized like types.
  static final Matcher _enum = _members('enum', [
    _common,
    // Only the base type follows a colon.
    // Anywhere else, a name such as `string` is a value.
    Matcher.regex(r'(?<=:\s*)\w+', tag: Tags.builtInType),
    Matcher.regex(_identifier, tag: SchemaTokens.constant),
  ]);

  /// A `union` declaration, such as `union Item { Book, Audio:Recording }`.
  ///
  /// Its members are types, even if attributes make them look like methods,
  /// such as in `Book (deprecated)`.
  static final Matcher _union = _members('union', [
    Matcher.regex('$_identifier(?=\\.)', tag: Tags.identifier),
    // A member can have an alias, such as `Audio` in `Audio:Recording`.
    Matcher.regex('$_identifier(?=\\s*:)', tag: Tags.property),
    _common,
    _builtInTypes,
    Matcher.regex(_identifier, tag: Tags.type),
  ]);

  /// A declaration that starts with [keyword] and has [members] in braces.
  ///
  /// Both the declaration and its members can have [_attributes].
  static Matcher _members(String keyword, List<Matcher> members) =>
      Matcher.wrapped(
        begin: SchemaTokens.declaration(keyword, Tags.type),
        // Neither a `;` nor two names in a row are valid here,
        // so they likely follow a missing `}`.
        end: Matcher.regex(r'\}|(?=;|\w+\s+\w)', tag: Tags.punctuation),
        content: Matcher.options([
          Matcher.verbatim('{', tag: Tags.punctuation),
          _attributes,
          ...members,
        ]),
        literal: false,
      );

  /// A list of attributes in parentheses, such as `(id: 0, required)`.
  static final Matcher _attributes = Matcher.wrapped(
    begin: Matcher.verbatim('(', tag: Tags.punctuation),
    // A missing `)` shouldn't turn the next field into an attribute,
    // but a list can continue on the next line after `(` or `,`.
    // Even then, a line that starts like `pages:int` is a field,
    // since the value of an attribute is a number or a string.
    end: Matcher.regex(
      r'\)|(?=[;{}])|(?<![(,]\s*)$|(?=^\s*\w+\s*:\s*[a-zA-Z_[])',
      tag: Tags.punctuation,
    ),
    content: Matcher.options([
      _common,
      Matcher.regex(_identifier, tag: Tags.annotation),
    ]),
    literal: false,
  );

  /// The tokens that look the same in every context,
  /// such as literals, comments, and separators.
  static final Matcher _common = Matcher.options([
    Matcher.regex(r'[,:]', tag: Tags.separator),
    // Match hexadecimal floats before integers so `0x1.0p-8` stays together.
    Matcher.regex(
      r'[+-]?0x[\da-f.]+p[+-]?\d+',
      caseSensitive: false,
      tag: Tags.floatLiteral,
    ),
    Matcher.regex(r'[+-]?(?:inf(?:inity)?|nan)\b', tag: Tags.floatLiteral),
    SchemaTokens.numbers,
    Matcher.regex(r'[=+-]', tag: Tags.operator),
    Matcher.verbatim('.', tag: Tags.accessor),
    Matcher.regex(r'true\b', tag: Tags.trueLiteral),
    Matcher.regex(r'false\b', tag: Tags.falseLiteral),
    Matcher.regex(r'null\b', tag: Tags.nullLiteral),
    SchemaTokens.strings,
    Matcher.regex(r'///.*', tag: Tags.docComment),
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    SchemaTokens.blockComment,
  ]);

  /// The names of built-in types, such as `ubyte`, `float32`, and `string`.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'bool',
    'byte',
    'ubyte',
    'short',
    'ushort',
    'int',
    'uint',
    'long',
    'ulong',
    'float',
    'double',
    'string',
    for (final width in const [8, 16, 32, 64]) ...['int$width', 'uint$width'],
    'float32',
    'float64',
  ]);
}
