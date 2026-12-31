import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting AIDL (Android Interface Definition Language),
/// which defines the interfaces that Android processes use to communicate.
///
/// The syntax follows the [AIDL language reference][].
///
/// [AIDL language reference]:
///   https://source.android.com/docs/core/architecture/aidl/aidl-language
@internal
final class AidlGrammar extends MatcherGrammar {
  const AidlGrammar();

  /// The pattern for a single name, such as `Bundle` in `android.os.Bundle`.
  static const String _identifier = SchemaTokens.identifier;

  @override
  List<Matcher> get matchers => [
    _parentheses,
    _common,
    // Outside of parentheses, a name before a `;` or `=` is likely a field.
    Matcher.regex('$_identifier(?=\\s*[;=])', tag: Tags.property),
    Matcher.regex(_identifier, tag: Tags.identifier),
  ];

  /// A parameter list, an annotation's arguments, or a grouped expression.
  ///
  /// Names that no other rule matches are parameters.
  /// The rules in [_common] also apply here,
  /// so the next method is still highlighted if a `)` is missing.
  static final Matcher _parentheses = Matcher.wrapped(
    begin: Matcher.verbatim('(', tag: Tags.punctuation),
    // If the `)` is missing, end at the next `;` or brace instead.
    end: Matcher.regex(r'\)|(?=[;{}])', tag: Tags.punctuation),
    nestable: true,
    literal: false,
    content: Matcher.options([
      // Only an annotation's argument has a single `=` after it here.
      // It can be capitalized, such as `Clone` in `@RustDerive(Clone=true)`,
      // so check for it before `_common` matches it as a constant.
      Matcher.regex('$_identifier(?=\\s*=(?!=))', tag: Tags.property),
      _common,
      Matcher.regex(_identifier, tag: Tags.parameter),
    ]),
  );

  /// The rules that apply both inside and outside [_parentheses].
  ///
  /// The tokens next to a name are checked before its casing,
  /// since a type can be in all caps and a method can be capitalized.
  static final Matcher _common = Matcher.options([
    // A `)` can be left over if a brace ended its list early,
    // such as in `@SuppressWarnings(value={"out-nullable"})`.
    Matcher.regex(r'[;{})\[\]]', tag: Tags.punctuation),
    Matcher.regex(r'//.*', tag: Tags.lineComment),
    SchemaTokens.docComment,
    SchemaTokens.blockComment,
    Matcher.regex('@$_identifier', tag: Tags.annotation),
    SchemaTokens.string('"', Tags.doubleQuoteString),
    SchemaTokens.string("'", Tags.characterLiteral),
    _numbers,
    Matcher.verbatim('.', tag: Tags.accessor),
    Matcher.verbatim(',', tag: Tags.separator),
    // A number can't be a type argument, so `FLAGS>>4` is a shift.
    // Otherwise, use spacing to distinguish operators from type arguments.
    Matcher.regex(r'(?:>>|[<>])(?=\s*\d)', tag: Tags.operator),
    Matcher.regex(r'(?<=\s)(?:>>|[<>])(?=\s|$)', tag: Tags.operator),
    Matcher.regex(
      r'<<|&&|\|\||[!=<>]=|[=+*/%&|^!~-]',
      tag: Tags.operator,
    ),
    Matcher.regex(r'[<>]', tag: Tags.punctuation),

    // A lowercase part of a qualified name is an ordinary name,
    // even if it's also a keyword, such as `package` in `my.package.Foo`.
    SchemaTokens.qualifiedNamePart,
    // Without this, `app` in `package app;` would look like a field.
    SchemaTokens.declaration('package', Tags.identifier),
    for (final keyword in const ['interface', 'parcelable', 'union', 'enum'])
      SchemaTokens.declaration(
        keyword,
        Tags.type,
        // In `parcelable android.os.Bundle;`, `android` is a package,
        // so leave the parts of a qualified name to the other rules.
        name: '$_identifier\\b(?!\\.)',
      ),
    Matcher.keywords(['import', 'const'], baseTag: Tags.declarationKeyword),
    Matcher.keywords([
      'oneway',
      'in',
      'out',
      'inout',
      'cpp_header',
      'ndk_header',
      'rust_type',
    ], baseTag: Tags.modifierKeyword),
    SchemaTokens.booleans,
    // A method can be capitalized like a type, such as `GetVersion()`.
    Matcher.regex('$_identifier(?=\\s*\\()', tag: Tags.function),
    _builtInTypes,
    // Check for a constant before `>` or `>>` followed by a number.
    Matcher.regex(r'[A-Z][A-Z0-9_]*(?=>>?\s*\d)', tag: SchemaTokens.constant),
    // A type can be in all caps like a constant,
    // such as `UUID` in `UUID id` or `List<UUID>`.
    Matcher.regex(r'[A-Z]\w*(?=\s+\w|[.\[>])', tag: Tags.type),
    // The lowercase prefix in `media.UUID` is a package, so `UUID` is a type.
    // The capitalized one in `Format.PCM` is an enum, so `PCM` is a constant.
    Matcher.regex(r'(?<=\b[a-z_]\w*\.)[A-Z]\w*', tag: Tags.type),
    // A constant isn't always in all caps, such as in `NSS_1x1 = 0`.
    Matcher.regex(r'[A-Z]\w*(?=\s*=)', tag: SchemaTokens.constant),
    Matcher.regex(r'[A-Z][A-Z0-9_]*\b', tag: SchemaTokens.constant),
    Matcher.regex(r'[A-Z]\w*', tag: Tags.type),
  ]);

  /// The names of built-in types, such as `int`, `List`, and `IBinder`.
  static final Matcher _builtInTypes = Matcher.builtInTypes([
    'void',
    'boolean',
    'byte',
    'char',
    'int',
    'long',
    'float',
    'double',
    'String',
    'CharSequence',
    'List',
    'Map',
    'IBinder',
    'FileDescriptor',
    'ParcelFileDescriptor',
    'ParcelableHolder',
  ]);

  /// Numeric literals, such as `48_000`, `0xffu8`, and `1.5e3f`.
  ///
  /// Unlike [SchemaTokens.numbers],
  /// these allow digit separators and width suffixes,
  /// and leave a leading sign to be matched as an operator.
  static final Matcher _numbers = Matcher.options([
    // A number assigned after a parameter list is the method's transaction ID,
    // such as in `void stop() = 4;`.
    Matcher.regex(
      r'(?<=\)\s*=\s*)\d[\d_]*',
      tag: const Tag('transaction-id', parent: Tags.integerLiteral),
    ),
    // Floats come first so an integer doesn't take their leading digits.
    Matcher.regex(
      r'(?:\d*\.\d+(?:[eE][+-]?\d+)?|\d+[eE][+-]?\d+)f?|\d+f\b',
      tag: Tags.floatLiteral,
    ),
    Matcher.regex(
      r'(?:0[xX][\da-fA-F_]+|\d[\d_]*)(?:u8|u32|u64|[lL])?',
      tag: Tags.integerLiteral,
    ),
  ]);
}
