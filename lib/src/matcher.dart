import 'package:meta/meta.dart';

import 'tag.dart';

/// Base class for defining a complete grammar of [matchers] for
/// turning source of a language or format into tagged tokens.
///
/// A grammar combines multiple [Matcher] instances to define
/// syntax highlighting rules for a specific language.
///
/// Subclasses should override [matchers] to provide the core matching rules.
///
/// At each position, the matchers are tried in order until one matches.
/// Whitespace separates tokens,
/// so it's matched and tagged with [Tags.whitespace] before trying them,
/// and grammars don't need whitespace rules.
/// The exception is inside a [Matcher.wrapped] span,
/// whose content is tried first unless it opts out,
/// so whitespace stays part of text such as a string or comment.
/// Text that nothing matches is tagged with [Tags.unknown].
abstract base class MatcherGrammar {
  /// Creates a new matcher grammar.
  const MatcherGrammar();

  /// The top-level collection of matchers that define the grammar rules.
  @useResult
  List<Matcher> get matchers;
}

/// A pattern matcher that can identify and tag specific text patterns.
///
/// Matchers are used to define syntax highlighting rules for
/// different programming languages and text formats.
/// Each matcher can optionally be associated with a [Tag] that defines how
/// the matched text should be styled or categorized.
///
/// Use one of the provided factory constructors to create a matcher that
/// corresponds to your desired matching functionality:
///
/// - [Matcher.regex]
/// - [Matcher.verbatim]
/// - [Matcher.capture]
/// - [Matcher.select]
/// - [Matcher.wrapped]
/// - [Matcher.options]
/// - [Matcher.include]
///
/// There are also a few utility matchers that help with
/// common use cases such as matching a large set of patterns:
///
/// - [Matcher.keywords]
/// - [Matcher.builtInTypes]
sealed class Matcher {
  /// An optional tag associated with this matcher.
  ///
  /// When this matcher successfully identifies a pattern,
  /// the matched text is be tagged with this [Tag].
  final Tag? tag;

  /// Creates a new matcher with an optional [tag].
  Matcher({this.tag});

  /// Creates a matcher that matches with a Dart [RegExp]
  /// created from the specified regular expression [pattern].
  ///
  /// The regular expression is created with the
  /// [RegExp.isUnicode] and [RegExp.isMultiLine] flags enabled.
  ///
  /// If [caseSensitive] is set to `false`,
  /// the pattern matches regardless of case,
  /// corresponding to [RegExp.isCaseSensitive].
  ///
  /// The optional [tag] is applied to any text that matches the pattern.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Match single-line comments.
  /// Matcher.regex(r'//.*$', tag: Tags.lineComment)
  /// ```
  factory Matcher.regex(
    String pattern, {
    Tag? tag,
    bool caseSensitive = true,
  }) => PatternMatcher._(
    pattern: RegExp(
      pattern,
      unicode: true,
      multiLine: true,
      caseSensitive: caseSensitive,
    ),
    tag: tag,
  );

  /// Creates a matcher that matches the exact literal [pattern].
  ///
  /// Unlike [Matcher.regex], this performs exact string matching without
  /// any regular expression interpretation.
  ///
  /// The optional [tag] is applied to any text that matches the pattern.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Match the exact keyword "function".
  /// Matcher.verbatim('function', tag: Tags.keyword)
  /// ```
  factory Matcher.verbatim(String pattern, {Tag? tag}) =>
      PatternMatcher._(pattern: pattern, tag: tag);

  /// Creates a matcher that captures groups with a Dart [RegExp]
  /// created from the specified regular expression [pattern].
  ///
  /// Each capture group in the [pattern] is be tagged with
  /// the corresponding [Tag] from the [captures] list.
  /// The number of items in [captures] should
  /// match the number of capture groups in the pattern.
  ///
  /// If [caseSensitive] is set to `false`,
  /// the pattern matches regardless of case,
  /// corresponding to [RegExp.isCaseSensitive].
  ///
  /// The optional [tag] is applied to the entire span of text matched.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Capture function names and parameters separately.
  /// Matcher.capture(
  ///   RegExp(r'(\w+)\s*\((.*)\)'),
  ///   captures: [Tags.function, Tags.parameter],
  /// )
  /// ```
  factory Matcher.capture(
    String pattern, {
    required List<Tag> captures,
    Tag? tag,
    bool caseSensitive = true,
  }) => CaptureMatcher._(
    pattern: RegExp(
      pattern,
      unicode: true,
      multiLine: true,
      caseSensitive: caseSensitive,
    ),
    captures: captures,
    tag: tag,
  );

  /// Uses [pattern] to select a matcher for the current position.
  ///
  /// The selected matcher starts at the same position as the match.
  /// This lets an opening delimiter determine how its content ends.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Match strings that end with as many `#` as they start with.
  /// Matcher.select('(#*)"', (match) => Matcher.wrapped(
  ///   begin: Matcher.verbatim(match[0]!),
  ///   end: Matcher.verbatim('"${match[1]}'),
  ///   content: Matcher.regex('[^"]+|"'),
  ///   tag: Tags.doubleQuoteString,
  /// ));
  /// ```
  factory Matcher.select(String pattern, Matcher Function(Match) select) =>
      SelectMatcher._(
        pattern: RegExp(pattern, unicode: true, multiLine: true),
        select: select,
      );

  /// Creates a matcher for content wrapped between [begin] and [end] matchers.
  ///
  /// This is useful for matching constructs such as strings or comments that
  /// have distinct start and end delimiters or span across multiple-lines.
  ///
  /// The [content] matcher defines how to
  /// match the text between the delimiters.
  /// If it's omitted, only whitespace is expected between them.
  ///
  /// If [end] is `null`, the construct has no closing delimiter and
  /// [content] is matched through to the end of the input. This suits
  /// formats where an opening token selects the rules for
  /// everything that follows, such as a leading mode or section marker.
  ///
  /// If [nestable] is true, additional [begin] delimiters within the
  /// content must each be closed by [end] before the region ends.
  ///
  /// By default, the construct is [literal] and [content] is tried
  /// before whitespace, so whitespace stays part of literal text,
  /// such as a string or comment.
  /// For a span of tokens, such as a block or an argument list,
  /// pass false to match the whitespace between them before [content],
  /// which saves trying [content] against it.
  /// Either way, [end] is tried before whitespace.
  ///
  /// The optional [tag] applies to the entire wrapped construct.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Match strings wrapped in double quotes.
  /// Matcher.wrapped(
  ///   begin: Matcher.verbatim('"'),
  ///   end: Matcher.verbatim('"'),
  ///   content: Matcher.regex(r'[^"]*'),
  ///   tag: Tags.doubleQuoteString,
  /// );
  /// ```
  factory Matcher.wrapped({
    required Matcher begin,
    required Matcher? end,
    Matcher? content,
    bool nestable = false,
    bool literal = true,
    Tag? tag,
  }) => WrappedMatcher._(
    begin: begin,
    end: end,
    content: content ?? _nothing,
    nestable: nestable,
    literal: literal,
    tag: tag,
  );

  /// Creates a matcher that tries multiple alternative [matchers].
  ///
  /// The matcher attempts to match each of the provided [matchers]
  /// in the specified order until one succeeds.
  ///
  /// This can be useful for defining groups of related patterns,
  /// such as keywords or operators.
  ///
  /// The optional [tag] applies when any of the alternative matchers succeed.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Match various loop keywords.
  /// Matcher.options([
  ///   Matcher.verbatim('for'),
  ///   Matcher.verbatim('while'),
  ///   Matcher.verbatim('do'),
  /// ], tag: Tags.keyword)
  /// ```
  factory Matcher.options(List<Matcher> matchers, {Tag? tag}) =>
      OptionsMatcher._(matchers: matchers, tag: tag);

  /// Creates a matcher that lazily includes the
  /// matcher returned by [matchGenerator].
  ///
  /// This is useful for creating recursive or self-referential grammar rules.
  /// The [matchGenerator] function is called when the matcher is needed,
  /// allowing for forward references and circular dependencies.
  ///
  /// The optional [tag] applies to matches from the generated matcher.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Reference a matcher that might recursively include this one.
  /// Matcher.include(() => expressionMatcher, tag: Tags.expression)
  /// ```
  factory Matcher.include(Matcher Function() matchGenerator, {Tag? tag}) =>
      IncludeMatcher._(matchGenerator: matchGenerator, tag: tag);

  /// Creates a matcher for a list of language keywords,
  /// such as `class`, `if`, and `for`.
  ///
  /// Each keyword in the list is matched as a whole word and
  /// tagged with a tag of the keyword name and [baseTag] as the parent.
  /// Keywords are matched literally, not as regular expressions.
  ///
  /// The [keywords] list must not be empty.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Match common programming keywords.
  /// Matcher.keywords([
  ///   'if', 'else', 'while', 'for', 'return'
  /// ], baseTag: Tags.keyword)
  /// ```
  factory Matcher.keywords(
    List<String> keywords, {
    Tag baseTag = Tags.keyword,
  }) {
    // Without any keywords, the pattern would match an empty string.
    assert(keywords.isNotEmpty, 'At least one keyword is required.');
    final matchers = {
      for (final keyword in keywords)
        keyword: Matcher.verbatim(keyword, tag: Tag(keyword, parent: baseTag)),
    };
    // A single regular expression rules out other names in one attempt.
    // It ends with a lookahead rather than `\b` to support keywords that
    // end with punctuation, such as Ruby's `defined?`.
    return Matcher.select(
      '\\b(?:${keywords.map(RegExp.escape).join('|')})(?!\\w)',
      (match) => matchers[match[0]]!,
    );
  }

  /// Creates a matcher for a list of built-in type names.
  ///
  /// Each type name is matched as a whole word and
  /// tagged with [Tags.builtInType] or the specified [tag].
  /// Unlike [Matcher.keywords], all types share the same tag,
  /// so a single regular expression matches all of them.
  ///
  /// The [builtInTypes] list must not be empty.
  ///
  /// Usage example:
  ///
  /// ```dart
  /// // Match primitive types in a language.
  /// Matcher.builtInTypes([
  ///   'int', 'string', 'bool', 'double'
  /// ], tag: Tags.builtInType)
  /// ```
  factory Matcher.builtInTypes(
    List<String> builtInTypes, {
    Tag tag = Tags.builtInType,
  }) {
    // Without any names, the pattern would match an empty string.
    assert(builtInTypes.isNotEmpty, 'At least one type name is required.');
    return Matcher.regex('\\b(?:${builtInTypes.join('|')})\\b', tag: tag);
  }
}

@internal
final class PatternMatcher extends Matcher {
  final Pattern pattern;

  PatternMatcher._({required this.pattern, super.tag});
}

@internal
final class CaptureMatcher extends Matcher {
  final RegExp pattern;
  final List<Tag> captures;

  CaptureMatcher._({
    required this.pattern,
    required this.captures,
    super.tag,
  });
}

@internal
final class SelectMatcher extends Matcher {
  final RegExp pattern;
  final Matcher Function(Match) select;

  SelectMatcher._({required this.pattern, required this.select});
}

@internal
final class WrappedMatcher extends Matcher {
  final Matcher begin;

  /// The closing delimiter, or `null` if the
  /// content runs through to the end of the input.
  final Matcher? end;

  final Matcher content;
  final bool nestable;

  /// Whether [content] is tried before whitespace,
  /// so whitespace inside stays part of the content.
  final bool literal;

  WrappedMatcher._({
    required this.begin,
    required this.end,
    required this.content,
    required this.nestable,
    required this.literal,
    super.tag,
  });
}

/// The content of a [Matcher.wrapped] without any, which never matches.
final Matcher _nothing = Matcher.options(const []);

@internal
final class OptionsMatcher extends Matcher {
  final List<Matcher> matchers;

  OptionsMatcher._({required this.matchers, super.tag});
}

@internal
final class IncludeMatcher extends Matcher {
  final Matcher Function() matchGenerator;

  IncludeMatcher._({required this.matchGenerator, super.tag});
}
