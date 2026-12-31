import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting Apache Thrift IDL files (`.thrift`).
@internal
final class ThriftGrammar extends MatcherGrammar {
  const ThriftGrammar();

  /// The pattern for a single name, such as `Book` or `user_id`.
  static const String _identifier = SchemaTokens.identifier;

  /// The pattern for a name that can contain dots, such as `shared.Author`.
  static const String _qualifiedName = r'[a-zA-Z_][\w.]*';

  /// The pattern for a field's type and the start of what follows it.
  ///
  /// A type comes before a name, the `<` of a container,
  /// or the `(` of an annotation list.
  static const String _fieldType = '$_qualifiedName(?:\\s+[a-zA-Z_]|\\s*[<(])';

  /// The pattern for the start of a field, such as `1:` or `string title`.
  ///
  /// This tells a list of parameters or exceptions
  /// apart from a list of annotations.
  static const String _fieldStart = '(?:[+\\d-]|$_fieldType)';

  /// The pattern for a numbered field up to a `(`, such as `1: string name`.
  static const String _numberedField = r'\d\s*:[^(){}]*';

  /// The pattern for the keyword that starts a declaration, such as `struct`.
  ///
  /// These keywords are reserved, so they can't name a type or an enum value.
  static const String _declarationStart =
      '(?:const|enum|exception|service|struct|typedef|union)\\b';

  /// The top-level matchers, in the order they're tried.
  ///
  /// Names identified by their position come before most keywords and types,
  /// since a field can share its name with one, such as `uuid`.
  @override
  List<Matcher> get matchers => [
    // Look for a type after the colon so that map keys,
    // such as in `{1: true}`, stay ordinary integers.
    Matcher.regex(
      '[+-]?\\d+(?=\\s*:\\s*$_fieldType)',
      tag: const Tag('field-id', parent: Tags.integerLiteral),
    ),
    // Parameters can't start after a numbered field or a closing bracket.
    // Check for the `(` first to avoid looking back from every token.
    Matcher.select(
      '(?=\\()(?<=$_numberedField|[})>]\\s*)',
      (_) => _closedAnnotations,
    ),
    _annotations,
    _common,
    // In `shared.State.Ready`, the prefix names an included file
    // and the capitalized name before the second dot names an enum.
    Matcher.regex(r'[a-z_]\w*(?=\.)', tag: Tags.identifier),
    Matcher.regex(r'[A-Z]\w*(?=\.)', tag: Tags.type),
    // Without these, `throws (` would look like a method
    // and the service after `extends` would look like a field's name.
    Matcher.keywords(['extends', 'throws']),
    Matcher.regex(r'(?<=\bextends\s+)\w+', tag: Tags.type),
    // A parameter list can be empty or start with a field.
    // If a comment comes first, a space before `(` suggests annotations.
    // After a numbered field the parentheses always contain annotations.
    Matcher.regex(
      '$_identifier(?=\\s*\\(\\s*(?:\\)|$_fieldStart)'
      r'|\(\s*(?:#|/[*/]))'
      '(?<!$_numberedField)',
      tag: Tags.function,
    ),
    // The last name after a type belongs to a field,
    // even if it's also a keyword or built-in type,
    // such as `uuid` in `string uuid`.
    // After a modifier, it's the type of an unfinished field instead,
    // such as in `1: optional string`.
    Matcher.regex(
      r'(?<=\w\s+|[>)]\s*)(?<!\b(?:required|optional|oneway)\s+)'
      r'\w+\b(?!\s+[a-zA-Z_]|\s*<|\(\s*$)',
      tag: Tags.property,
    ),
    _builtInTypes,
    // If the line ends right after the `(`, assume that
    // `search(` is a method and that `name (` is a field with annotations.
    // Built-in types come first since they can also have annotations.
    Matcher.regex('$_identifier(?=\\(\\s*\$)', tag: Tags.function),
    SchemaTokens.namespace,
    _constOrTypedef,
    _enum,
    for (final keyword in const ['struct', 'union', 'exception', 'service'])
      SchemaTokens.declaration(keyword, Tags.type, name: _qualifiedName),
    Matcher.keywords([
      'include',
      'cpp_include',
    ], baseTag: Tags.declarationKeyword),
    Matcher.keywords([
      'required',
      'optional',
      'oneway',
    ], baseTag: Tags.modifierKeyword),
    SchemaTokens.booleans,
    // Any other name in the position of a type is one,
    // even if it's lowercase, such as `user_id` in `user_id owner`.
    Matcher.regex(
      r'(?<=<\s*)\w+|\w+(?=\s+[a-zA-Z_]|\s*[>{])',
      tag: Tags.type,
    ),
    // Enum values and defaults can be capitalized like types,
    // such as `Ready` in `State.Ready`.
    Matcher.regex(r'(?<=\b[A-Z]\w*\.|=\s*)\w+', tag: SchemaTokens.constant),
    // Anywhere else, only all caps suggests a constant.
    Matcher.regex(r'[A-Z][A-Z0-9_]+\b', tag: SchemaTokens.constant),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ];

  /// A `typedef`, or the part of a `const` declaration before its value.
  ///
  /// The name before a `=` is a constant.
  /// The others are types, including the new name in a `typedef`.
  static final Matcher _constOrTypedef = Matcher.wrapped(
    begin: Matcher.keywords([
      'const',
      'typedef',
    ], baseTag: Tags.declarationKeyword),
    // Leave the value after a `=` to the top-level matchers,
    // and don't carry an unfinished declaration onto the next line.
    // An unclosed annotation list can still reach the next declaration.
    end: Matcher.regex('(?=[=;{}]|$_declarationStart|\$)'),
    content: Matcher.options([
      _closedAnnotations,
      _annotations,
      _common,
      Matcher.regex('$_identifier(?=\\s*=)', tag: SchemaTokens.constant),
      Matcher.regex('$_identifier(?=\\.)', tag: Tags.identifier),
      _builtInTypes,
      Matcher.regex(_identifier, tag: Tags.type),
    ]),
    literal: false,
  );

  /// An `enum` declaration, such as `enum State { Open, Closed }`.
  ///
  /// Its values are constants, even if they're capitalized like types.
  static final Matcher _enum = Matcher.wrapped(
    begin: SchemaTokens.declaration('enum', Tags.type, name: _qualifiedName),
    // If the `}` is missing, the next declaration ends the enum.
    end: Matcher.regex('\\}|(?=$_declarationStart)', tag: Tags.punctuation),
    content: Matcher.options([
      _closedAnnotations,
      _annotations,
      _common,
      Matcher.regex(_identifier, tag: SchemaTokens.constant),
    ]),
    literal: false,
  );

  /// A list of annotations, such as `(deprecated, format = "date")`.
  ///
  /// This also matches the `(` of a parameter or exception list,
  /// but stops before the first field to leave it to the top-level matchers.
  static final Matcher _annotations = Matcher.wrapped(
    begin: Matcher.verbatim('(', tag: Tags.punctuation),
    // Separators are optional and comments can come between annotations,
    // so a line break doesn't end the list.
    // If the `)` is missing,
    // a brace or the start of a field or declaration does.
    end: Matcher.regex('\\)|(?=[{}]|$_fieldStart)', tag: Tags.punctuation),
    content: _annotationContent,
    literal: false,
  );

  /// A list of annotations that ends on the same line,
  /// such as `(deprecated immutable)`.
  ///
  /// Two names in a row look like the start of a field,
  /// so [_annotations] stops before them.
  /// This matches them as annotations instead,
  /// so only use it where a list of parameters can't start.
  static final Matcher _closedAnnotations = Matcher.wrapped(
    begin: Matcher.regex(r'\((?=[^(){}]*\))', tag: Tags.punctuation),
    end: Matcher.verbatim(')', tag: Tags.punctuation),
    content: _annotationContent,
    literal: false,
  );

  /// The names, values, and separators in a list of annotations.
  static final Matcher _annotationContent = Matcher.options([
    Matcher.regex(_qualifiedName, tag: Tags.annotation),
    _common,
  ]);

  /// The tokens that look the same in every context,
  /// such as numbers, strings, and comments.
  static final Matcher _common = Matcher.options([
    Matcher.regex(r'[{})<>\[\];]', tag: Tags.punctuation),
    Matcher.regex(r'[,:]', tag: Tags.separator),
    // Match numbers before operators and dots to keep `-.5` together.
    SchemaTokens.numbers,
    Matcher.regex(r'[=+-]', tag: Tags.operator),
    Matcher.verbatim('.', tag: Tags.accessor),
    // Any container can set its C++ type, such as `set cpp_type "Ids" <i64>`.
    Matcher.keywords(['cpp_type'], baseTag: Tags.modifierKeyword),
    SchemaTokens.strings,
    Matcher.regex(r'(?://|#).*', tag: Tags.lineComment),
    SchemaTokens.docComment,
    SchemaTokens.blockComment,
  ]);

  /// The names of built-in types, such as `i32`, `string`, and `list`.
  ///
  /// This includes `void`, even though it's only valid as a return type.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'bool',
    'byte',
    'i8',
    'i16',
    'i32',
    'i64',
    'double',
    'string',
    'binary',
    'uuid',
    'list',
    'set',
    'map',
    'void',
  ]);
}
