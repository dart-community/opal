import 'package:opal/opal.dart';
import 'package:opal/src/matcher.dart';
import 'package:opal/src/matcher_language.dart';
import 'package:test/test.dart' hide Matcher, Tags;

void main() {
  group('MatcherLanguage', () {
    group('whitespace', () {
      test('separates tokens without a rule', () {
        final identifier = Matcher.regex(r'\w+', tag: Tags.identifier);

        expect(_tokenize('a  b', [identifier]), [
          ['a', Tags.identifier],
          ['  ', Tags.whitespace],
          ['b', Tags.identifier],
        ]);
      });

      test('is matched before rules that could start with it', () {
        final identifier = Matcher.regex('[ x]+', tag: Tags.identifier);

        expect(_tokenize(' x', [identifier]), [
          [' ', Tags.whitespace],
          ['x', Tags.identifier],
        ]);
      });

      test('is all that a wrapped matcher without content matches', () {
        final parentheses = Matcher.wrapped(
          begin: Matcher.verbatim('(', tag: Tags.punctuation),
          end: Matcher.verbatim(')', tag: Tags.punctuation),
        );

        expect(_tokenize('( a)', [parentheses]), [
          ['(', Tags.punctuation],
          [' ', Tags.whitespace],
          ['a', Tags.unknown],
          [')', Tags.punctuation],
        ]);
      });

      test('is not part of an options matcher that ends a wrapped one', () {
        final parentheses = Matcher.wrapped(
          begin: Matcher.verbatim('(', tag: Tags.punctuation),
          end: Matcher.options([
            Matcher.verbatim(')', tag: Tags.punctuation),
          ]),
          content: Matcher.regex(r'\w+', tag: Tags.identifier),
        );

        expect(_tokenize('(a b)', [parentheses]), [
          ['(', Tags.punctuation],
          ['a', Tags.identifier],
          [' ', Tags.whitespace],
          ['b', Tags.identifier],
          [')', Tags.punctuation],
        ]);
      });
    });

    group('wrapped spans', () {
      const quoted = Tags.doubleQuoteString;

      Matcher string({bool literal = true}) => Matcher.wrapped(
        begin: Matcher.verbatim('"'),
        end: Matcher.verbatim('"'),
        content: Matcher.options([
          Matcher.options([Matcher.regex(r'\\.', tag: Tags.stringEscape)]),
          Matcher.regex(r'[^"\\]+', tag: Tags.stringContent),
        ]),
        literal: literal,
        tag: quoted,
      );

      test('keep whitespace as part of their content', () {
        expect(_tokenize(r'" a\n b"', [string()]), [
          ['"', quoted],
          [' a', quoted, Tags.stringContent],
          [r'\n', quoted, Tags.stringEscape],
          [' b', quoted, Tags.stringContent],
          ['"', quoted],
        ]);
      });

      test('match whitespace before their content if not literal', () {
        expect(_tokenize('" a"', [string(literal: false)]), [
          ['"', quoted],
          [' ', quoted, Tags.whitespace],
          ['a', quoted, Tags.stringContent],
          ['"', quoted],
        ]);
      });

      test('continue across line breaks and blank lines', () {
        expect(_tokenizeLines(['"a', '', 'b"', 'c'], [string()]), [
          [
            ['"', quoted],
            ['a', quoted, Tags.stringContent],
          ],
          <Object>[],
          [
            ['b', quoted, Tags.stringContent],
            ['"', quoted],
          ],
          [
            ['c', Tags.unknown],
          ],
        ]);
      });
    });
  });
}

/// Tokenizes the single line [input] with a grammar of [matchers],
/// returning each token as its content followed by its tags,
/// other than the base tag.
List<List<Object>> _tokenize(String input, List<Matcher> matchers) =>
    _tokenizeLines([input], matchers).single;

/// Tokenizes the [lines] with a grammar of [matchers],
/// returning the tokens of each line as [_tokenize] does.
List<List<List<Object>>> _tokenizeLines(
  List<String> lines,
  List<Matcher> matchers,
) {
  final language = MatcherLanguage(
    name: 'test',
    grammar: _TestGrammar(matchers),
    baseTag: Tags.codeSource,
  );

  return [
    for (final line in language.tokenize(lines))
      [
        for (final token in line) [token.content, ...token.tags.skip(1)],
      ],
  ];
}

final class _TestGrammar extends MatcherGrammar {
  @override
  final List<Matcher> matchers;

  _TestGrammar(this.matchers);
}
