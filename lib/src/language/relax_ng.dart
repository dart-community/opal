import 'package:meta/meta.dart';

import '../matcher.dart';
import '../tag.dart';
import 'schema_shared.dart';

/// A grammar for highlighting RELAX NG Compact Syntax,
/// a language for describing the structure of XML documents.
///
/// The syntax follows the [RELAX NG Compact Syntax specification][].
///
/// [RELAX NG Compact Syntax specification]:
///   https://relaxng.org/compact-20021121.html
@internal
final class RelaxNgGrammar extends MatcherGrammar {
  const RelaxNgGrammar();

  /// The pattern for a character that can follow the first one in a [_name].
  static const String _namePart = r'[\p{ID_Continue}.\u200C\u200D-]';

  /// The pattern for a single name, such as `lang` in `xml:lang`.
  ///
  /// This approximates the characters that XML allows in names.
  static const String _name = '[_\\p{ID_Start}]$_namePart*';

  /// The pattern for a [_name] with an optional leading backslash,
  /// which lets a keyword serve as an ordinary name, such as `\list`.
  static const String _identifier = r'\\?' + _name;

  /// The pattern for a name before an assignment,
  /// such as `card` in `card |= address`.
  static const String _definition = '$_identifier(?=\\s*[|&]?=)';

  /// The tag for namespace and datatype prefixes, such as `xsd` in `xsd:date`.
  static const Tag _namespace = Tag('namespace', parent: Tags.identifier);

  /// The tag for element names, such as `card` in `element card { text }`.
  static const Tag _element = Tag('name', parent: Tags.tag);

  @override
  List<Matcher> get matchers => [
    _common,
    // Don't use `\b` here, since it would also match an escaped `\inherit`.
    Matcher.regex(
      '(?<=(?:^|\\s)inherit\\s*=\\s*)$_identifier',
      tag: _namespace,
    ),
    // Check the whole word so `element-name` and `ns:element` stay names.
    Matcher.select('(?<!:)[a-zA-Z]+(?!$_namePart)', (_) => _words),
    _annotationElement,
    // Name classes and annotations match their own names,
    // so any other name with a prefix is a datatype.
    _datatype(Matcher.regex('(?<=:)$_name', tag: Tags.type)),
    Matcher.regex(_definition, tag: Tags.function),
    Matcher.regex(_identifier, tag: Tags.variable),
  ];

  /// The keywords and built-in types.
  ///
  /// Some also match what follows them,
  /// such as the prefix after `namespace` or the name class after `element`.
  static final Matcher _words = Matcher.options([
    SchemaTokens.declaration('namespace', _namespace, name: _identifier),
    SchemaTokens.declaration('datatypes', _namespace, name: _identifier),
    Matcher.keywords([
      'default',
      'grammar',
      'div',
      'include',
      'start',
    ], baseTag: Tags.declarationKeyword),
    _nameClass('element', _element),
    _nameClass('attribute', Tags.property),
    Matcher.keywords([
      'empty',
      'external',
      'inherit',
      'list',
      'mixed',
      'notAllowed',
      'parent',
      'text',
    ]),
    _datatype(Matcher.builtInTypes(['string', 'token'])),
  ]);

  /// The [keyword] `element` or `attribute`, the name class after it,
  /// and the opening `{` of its content, such as `attribute * - xml:* {`.
  ///
  /// A name class specifies which names are allowed.
  /// The names in it are tagged with [tag].
  static Matcher _nameClass(String keyword, Tag tag) => Matcher.wrapped(
    begin: Matcher.keywords([keyword]),
    // If the `{` is missing, leave the next definition to the outer rules.
    end: Matcher.regex('\\{|(?=[},=]|$_definition)', tag: Tags.punctuation),
    content: _names(tag),
    literal: false,
  );

  /// A datatype's [name] and its optional [_parameters],
  /// such as `xsd:int { maxInclusive = "9" }`.
  ///
  /// Comments and line breaks can separate the two.
  static Matcher _datatype(Matcher name) => Matcher.wrapped(
    begin: name,
    // Without parameters, end before the next token that isn't a comment.
    end: Matcher.options([_parameters, Matcher.regex(r'(?=[^\s#])')]),
    content: _comments,
    literal: false,
  );

  /// The parameters of a [_datatype], such as `{ pattern = "[A-Z]+" }`.
  static final Matcher _parameters = Matcher.wrapped(
    begin: Matcher.verbatim('{', tag: Tags.punctuation),
    // If the `}` is missing, end before the next `{`.
    end: Matcher.regex(r'\}|(?=\{)', tag: Tags.punctuation),
    content: _names(Tags.parameter),
    literal: false,
  );

  /// The name of an annotation element,
  /// such as `note` in `doc:note [ "Draft" ]`.
  static final Matcher _annotationElement = Matcher.regex(
    '$_name(?=\\s*\\[)',
    tag: Tags.annotation,
  );

  /// The opening `[` of an annotation and the attributes after it,
  /// such as `[ xml:lang = "en"`.
  ///
  /// Attributes come before any child elements, so this ends
  /// before the next bracket or brace instead of tracking nested annotations.
  static final Matcher _annotationAttributes = Matcher.wrapped(
    begin: Matcher.verbatim('[', tag: Tags.punctuation),
    end: Matcher.regex(r'(?=[\[\]{}])'),
    content: _names(Tags.property),
    literal: false,
  );

  /// The rules for a context where names have a single role,
  /// such as [_parameters].
  ///
  /// The names are tagged with [tag],
  /// even if they're also keywords or built-in types.
  static Matcher _names(Tag tag) => Matcher.options([
    _common,
    _annotationElement,
    Matcher.regex(_identifier, tag: tag),
  ]);

  /// Comments, which start with `#`, or with `##` if they're documentation.
  static final Matcher _comments = Matcher.options([
    Matcher.regex(r'##.*', tag: Tags.docComment),
    Matcher.regex(r'#.*', tag: Tags.lineComment),
  ]);

  /// The rules that apply both at the top level and inside [_names].
  static final Matcher _common = Matcher.options([
    _comments,
    // Annotations use these rules too, so include them lazily.
    Matcher.include(() => _annotationAttributes),
    Matcher.regex(r'[{}()\]]', tag: Tags.punctuation),
    Matcher.regex(r'[|&]=|>>|[=,|&?*+~-]', tag: Tags.operator),
    Matcher.regex('$_name(?=:)', tag: _namespace),
    Matcher.verbatim(':', tag: Tags.separator),
    Matcher.regex(_escape, tag: Tags.stringEscape),
    // Try triple quotes first so they aren't matched as an empty string.
    _string('"""', Tags.tripleQuoteString),
    _string("'''", Tags.tripleQuoteString),
    _string('"', Tags.doubleQuoteString),
    _string("'", Tags.singleQuoteString),
  ]);

  /// The pattern for a Unicode escape, such as `\x{A9}` or `\xx{A9}`.
  ///
  /// An escape can occur anywhere, even in a name.
  static const String _escape = r'\\x+\{[\da-fA-F]+\}';

  /// A string delimited by [quote].
  ///
  /// The whole string is tagged with [tag], including its quotes and escapes.
  static Matcher _string(String quote, Tag tag) => Matcher.wrapped(
    begin: Matcher.verbatim(quote, tag: Tag('begin', parent: tag)),
    // A triple-quoted string can contain an entire schema,
    // so only its closing quotes end it.
    // Any other string can't span lines, so it ends with its line if unclosed.
    end: Matcher.regex(
      quote.length == 1 ? '$quote|\$' : quote,
      tag: Tag('end', parent: tag),
    ),
    content: Matcher.options([
      Matcher.regex(_escape, tag: Tags.stringEscape),
      // Other backslashes are ordinary text, such as in the pattern `\d+`.
      Matcher.regex('(?:(?!$quote|$_escape).)+', tag: Tags.stringContent),
    ]),
    tag: tag,
  );
}
