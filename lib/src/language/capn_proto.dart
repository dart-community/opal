import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting Cap'n Proto schemas (`.capnp`).
@internal
final class CapnProtoGrammar extends MatcherGrammar {
  const CapnProtoGrammar();

  @override
  List<Matcher> get matchers => [
    Matcher.regex(r'[{}()\[\];]', tag: Tags.punctuation),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    Matcher.regex(r'#.*', tag: Tags.lineComment),
    Matcher.regex(
      r'@0x[\da-fA-F]+\b',
      tag: const Tag('id', parent: Tags.integerLiteral),
    ),
    Matcher.regex(
      r'@\d+\b',
      tag: const Tag('ordinal', parent: Tags.integerLiteral),
    ),
    // Leave the `import` in `$import "a.capnp".name` to `_names`.
    Matcher.regex(r'\$(?!import\b)\w+(?:\.\w+)*', tag: Tags.annotation),
    // Data literals also start with `0x`, so match them before numbers.
    _data,
    // A backtick quotes the rest of its line, including any `#` or backslash.
    Matcher.regex(r'`.*', tag: const Tag('raw', parent: Tags.stringLiteral)),
    SchemaTokens.strings,
    SchemaTokens.numbers,
    Matcher.verbatim('.', tag: Tags.accessor),
    _names,
    // Match operators after names to keep `-inf` together.
    Matcher.regex(r'->|[=*!+@$-]', tag: Tags.operator),
  ];

  /// Types, keywords, and other names.
  ///
  /// Rules that check a name's neighbors come before the keywords,
  /// since no word is reserved and even `struct` can name a field.
  static final Matcher _names = Matcher.options([
    // Types must be capitalized, including aliases and type parameters.
    // Any other name starts with a lowercase letter.
    _builtInTypes,
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),

    // Only a method has parameters or a type directly after its ordinal.
    Matcher.regex(
      r'[a-z]\w*(?=\s*@\d+\b\s*[(\[.a-zA-Z])',
      tag: Tags.function,
    ),
    // Only an enum value ends or has annotations directly after its ordinal.
    Matcher.regex(
      r'[a-z]\w*(?=\s*@\d+\b\s*[;$])',
      tag: SchemaTokens.constant,
    ),
    // Parameters and results have a type but no ordinal.
    // So do named groups and unions, but those are fields.
    Matcher.regex(
      r'[a-z]\w*(?=\s*:(?!\s*(?:group|union)\b))',
      tag: Tags.parameter,
    ),
    // This includes the fields in struct literals, such as `(id = 1)`.
    Matcher.regex(r'[a-z]\w*(?=\s*[@:=])', tag: Tags.property),
    // Arguments distinguish an annotation from a constant,
    // such as after the import in `$import "a.capnp".name("record")`.
    Matcher.regex(r'(?<=\.)[a-z]\w*(?=\s*\()', tag: Tags.annotation),
    // References to constants are always qualified, such as `Probe.limit`,
    // or `.limit` for a constant at the top level of the file.
    Matcher.regex(r'(?<=\.)[a-z]\w*', tag: SchemaTokens.constant),

    SchemaTokens.booleans,
    Matcher.regex(r'null\b', tag: Tags.nullLiteral),
    Matcher.keywords(['void'], baseTag: Tags.literal),
    Matcher.regex(r'(?:-?inf|nan)\b', tag: Tags.floatLiteral),
    // An enum default can share a name with a keyword, such as `struct`.
    // Require a delimiter since an import path can be on the next line.
    Matcher.regex(r'(?<==\s*)[a-z]\w*(?=\s*[,;)])', tag: SchemaTokens.constant),

    for (final keyword in const ['struct', 'enum', 'interface'])
      SchemaTokens.declaration(keyword, Tags.type),
    SchemaTokens.declaration('const', SchemaTokens.constant),
    SchemaTokens.declaration('annotation', Tags.annotation),
    // An alias can omit its name, such as in `using import "a.capnp".Item;`,
    // so `using` is matched on its own.
    Matcher.keywords([
      'using',
      'import',
      'union',
      'group',
    ], baseTag: Tags.declarationKeyword),
    Matcher.keywords(['extends', 'embed']),
    // `stream` is only a keyword in place of a method's results.
    Matcher.regex(
      r'(?<=->\s*)stream\b',
      tag: const Tag('stream', parent: Tags.keyword),
    ),
    // These are only keywords as an annotation's targets,
    // such as in `annotation since(file, field) :Text;`.
    for (final word in const ['file', 'field', 'enumerant', 'method', 'param'])
      Matcher.regex(
        '(?<=[(,]\\s*)$word(?=\\s*[,)])',
        tag: Tag(word, parent: Tags.keyword),
      ),
    // An unqualified name in a default or list is an enum value,
    // such as `queued` in `= queued`.
    Matcher.regex(r'(?<=[=,\[]\s*)[a-z]\w*', tag: SchemaTokens.constant),
    Matcher.regex(SchemaTokens.identifier, tag: Tags.identifier),
  ]);

  /// The names of built-in types, such as `UInt32`, `Text`, and `List`.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'Void',
    'Bool',
    for (final width in const [8, 16, 32, 64]) ...['Int$width', 'UInt$width'],
    'Float32',
    'Float64',
    'Text',
    'Data',
    'List',
    'AnyPointer',
    'AnyStruct',
    'AnyList',
    'Capability',
  ]);

  /// A data literal, such as `0x"50 52"`, which can span multiple lines.
  static final Matcher _data = Matcher.wrapped(
    begin: Matcher.regex(r'0x"[^"]*'),
    // If the closing quote is missing, end the literal before
    // the first line with anything other than hexadecimal digits.
    end: Matcher.regex(r'"|(?![\s\da-fA-F]*(?:"|$))'),
    content: Matcher.regex(r'[\s\da-fA-F]+'),
    tag: const Tag('data', parent: Tags.stringLiteral),
  );
}
