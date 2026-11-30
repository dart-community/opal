import 'language.dart';
import 'matcher.dart';
import 'tag.dart';
import 'token.dart';

/// A tokenizing language implementation that uses matchers to tokenize content.
final class MatcherLanguage extends Language {
  /// The root tag used for tokenizing the content.
  final Tag _baseTag;

  /// The matcher used to tokenize the content at the top level.
  final Matcher _topLevel;

  /// Creates a new [MatcherLanguage] instance for a language with
  /// the specified [name], [grammar], and [baseTag].
  ///
  /// [baseTag] is the root tag used for tokenizing the content
  /// and should usually have a source tag as its parent, such as:
  ///
  /// - [Tags.codeSource]
  /// - [Tags.dataSource]
  /// - [Tags.markupSource]
  /// - [Tags.textualSource]
  MatcherLanguage({
    required String name,
    required MatcherGrammar grammar,
    required Tag baseTag,
  }) : _topLevel = Matcher.options(grammar.matchers),
       _baseTag = baseTag,
       super(name);

  @override
  List<List<TaggedToken>> tokenize(List<String> content) =>
      _Tokenizer(content, _baseTag).tokenize(_topLevel);
}

final Matcher _whitespace = Matcher.regex(r'\s+', tag: Tags.whitespace);

/// Tokenizes one input with the matchers of a grammar.
final class _Tokenizer {
  _Tokenizer(List<String> lines, Tag baseTag)
    : _scanner = _LineScanner(lines),
      _tags = [baseTag];

  final _LineScanner _scanner;

  /// The tags of the matchers being tried, from least to most specific.
  final List<Tag> _tags;
  final List<List<TaggedToken>> _lines = [];
  List<TaggedToken> _lineTokens = [];
  final Map<Matcher Function(), Matcher> _included = {};

  List<List<TaggedToken>> tokenize(Matcher topLevel) {
    while (!_scanner.isDone) {
      _step(topLevel, literal: false);
    }

    // Add the last line if it has any tokens.
    if (_lineTokens.isNotEmpty) {
      _lines.add(_lineTokens);
    }

    return _lines;
  }

  /// Consumes the next token, trying whitespace before [content],
  /// or after it in a [literal] span.
  /// If neither matches, the next character is unknown.
  void _step(Matcher content, {required bool literal}) {
    // Only a zero-length match is possible at the end of a line,
    // and none is accepted here, so move straight to the next line.
    if (_scanner.isAtLineEnd) {
      _skipUnknown();
      return;
    }

    final matched = literal
        ? _try(content) || _try(_whitespace)
        : _try(_whitespace) || _try(content);
    if (!matched) {
      _skipUnknown();
    }
  }

  void _skipUnknown() {
    final char = _scanner.readChar();
    if (char == _newLineCodeUnit) {
      _lines.add(_lineTokens);
      _lineTokens = [];
    } else {
      _addToken(String.fromCharCode(char), Tags.unknown);
    }
  }

  /// Adds a token with the current tags and, if specified, [tag].
  void _addToken(String content, [Tag? tag]) {
    if (tag != null) {
      _tags.add(tag);
    }
    _lineTokens.add(TaggedToken(content, _tags));
    if (tag != null) {
      _tags.removeLast();
    }
  }

  /// Tries [matcher] at the current position,
  /// adding its tag to the tokens it matches.
  bool _try(Matcher matcher, {bool allowZeroLength = false}) {
    final tag = matcher.tag;
    if (tag != null) {
      _tags.add(tag);
    }
    final matched = _match(matcher, allowZeroLength: allowZeroLength);
    if (tag != null) {
      _tags.removeLast();
    }
    return matched;
  }

  bool _match(Matcher matcher, {required bool allowZeroLength}) {
    switch (matcher) {
      case PatternMatcher(:final pattern):
        if (_scanner.match(pattern) case final match?) {
          if (match.isZeroLength) {
            // Wrapped matchers can use a zero-width end sentinel
            // because accepting it exits the wrapping loop without
            // needing to advance the scanner.
            // Other zero-width matches would stall.
            return allowZeroLength;
          }
          _addToken(match[0]!);
          return true;
        }
      case CaptureMatcher(:final pattern, :final captures):
        if (_scanner.match(pattern) case final match?) {
          if (match.isZeroLength) {
            return false;
          }
          if (captures.length != match.groupCount) {
            throw StateError(
              'The amount of captures specified (${captures.length}) '
              'doesn\'t match the amount of non-full groups matched '
              '(${match.groupCount}).',
            );
          }
          for (var index = 0; index < captures.length; index += 1) {
            _addToken(match[index + 1]!, captures[index]);
          }
          return true;
        }
      case SelectMatcher(:final pattern, :final select):
        if (_scanner.peek(pattern) case final match?) {
          return _try(select(match), allowZeroLength: allowZeroLength);
        }
      case WrappedMatcher(:final begin):
        if (_try(begin)) {
          _matchUntilEnd(matcher);
          return true;
        }
      case OptionsMatcher(:final matchers):
        return matchers.any(
          (child) => _try(child, allowZeroLength: allowZeroLength),
        );
      case IncludeMatcher(:final matchGenerator):
        return _try(
          _included.putIfAbsent(matchGenerator, matchGenerator),
          allowZeroLength: allowZeroLength,
        );
    }

    return false;
  }

  /// Matches the content of [wrapped] after its begin matched,
  /// until its end matches.
  void _matchUntilEnd(WrappedMatcher wrapped) {
    final WrappedMatcher(:begin, :end, :content, :nestable, :literal) = wrapped;
    var depth = 1;
    while (depth > 0 && !_scanner.isDone) {
      if (end != null && _try(end, allowZeroLength: true)) {
        depth -= 1;
      } else if (nestable && _try(begin)) {
        depth += 1;
      } else {
        _step(content, literal: literal);
      }
    }
  }
}

/// A scanner that processes text line by line while
/// supporting multi-line patterns.
final class _LineScanner {
  final List<String> lines;
  int _currentLine = 0;
  int _positionInLine = 0;

  _LineScanner(this.lines);

  bool get isDone =>
      _currentLine >= lines.length ||
      (_currentLine == lines.length - 1 &&
          _positionInLine >= lines[_currentLine].length);

  String get _currentLineText =>
      _currentLine < lines.length ? lines[_currentLine] : '';

  /// Whether the position is past the last character of the current line.
  bool get isAtLineEnd => _positionInLine >= _currentLineText.length;

  /// Attempts to match the given pattern at the current position
  /// without advancing the position.
  Match? peek(Pattern pattern) =>
      isDone ? null : pattern.matchAsPrefix(_currentLineText, _positionInLine);

  /// Attempts to match the given pattern at the current position.
  ///
  /// If a match is found, advances the position past it then
  /// returns the corresponding [Match], otherwise returns `null`.
  Match? match(Pattern pattern) {
    final match = peek(pattern);
    if (match != null) {
      _positionInLine = match.end;
    }
    return match;
  }

  /// Reads and returns the next character, advancing the position.
  ///
  /// Returns `\n` when at end of a line, besides the final line.
  /// Throws an error if at end of text (as determined by [isDone]).
  int readChar() {
    if (isDone) {
      throw StateError('No more characters to read.');
    }

    if (isAtLineEnd) {
      // If not the last line, return a newline and move to next line.
      if (_currentLine < lines.length - 1) {
        _currentLine++;
        _positionInLine = 0;
        return _newLineCodeUnit;
      }
    }

    return _currentLineText.codeUnitAt(_positionInLine++);
  }
}

final int _newLineCodeUnit = '\n'.codeUnitAt(0);

extension on Match {
  bool get isZeroLength => group(0)?.isEmpty ?? true;
}
