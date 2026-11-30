import 'package:opal/opal.dart';
import 'package:opal/src/matcher.dart';
import 'package:test/test.dart' hide Matcher, Tags;

void main() {
  group('Matcher', () {
    group('factories', () {
      test('regex creates PatternMatcher with RegExp', () {
        final matcher = Matcher.regex(r'\d+', tag: Tags.numberLiteral);
        expect(matcher, isA<PatternMatcher>());
        expect(matcher.tag, equals(Tags.numberLiteral));

        final patternMatcher = matcher as PatternMatcher;
        expect(patternMatcher.pattern, isA<RegExp>());
        expect((patternMatcher.pattern as RegExp).pattern, equals(r'\d+'));
        expect((patternMatcher.pattern as RegExp).isUnicode, isTrue);
      });

      test('regex is case sensitive by default', () {
        final matcher = Matcher.regex(r'\d+') as PatternMatcher;
        expect((matcher.pattern as RegExp).isCaseSensitive, isTrue);

        final insensitiveMatcher =
            Matcher.regex(r'\d+', caseSensitive: false) as PatternMatcher;
        expect(
          (insensitiveMatcher.pattern as RegExp).isCaseSensitive,
          isFalse,
        );
      });

      test('verbatim creates PatternMatcher with String', () {
        final matcher = Matcher.verbatim('hello', tag: Tags.keyword);
        expect(matcher, isA<PatternMatcher>());
        expect(matcher.tag, equals(Tags.keyword));

        final patternMatcher = matcher as PatternMatcher;
        expect(patternMatcher.pattern, isA<String>());
        expect(patternMatcher.pattern, equals('hello'));
      });

      test('capture creates CaptureMatcher', () {
        const pattern = r'(\w+)\s*=\s*(\d+)';
        final captures = [Tags.identifier, Tags.numberLiteral];
        final matcher = Matcher.capture(
          pattern,
          captures: captures,
          tag: Tags.operator,
        );

        expect(matcher, isA<CaptureMatcher>());
        expect(matcher.tag, equals(Tags.operator));

        final captureMatcher = matcher as CaptureMatcher;
        expect(captureMatcher.pattern.pattern, equals(pattern));
        expect(captureMatcher.captures, equals(captures));
      });

      test('wrapped creates WrappedMatcher', () {
        final beginMatcher = Matcher.verbatim('(');
        final endMatcher = Matcher.verbatim(')');
        final contentMatcher = Matcher.regex(r'\w+');

        final matcher = Matcher.wrapped(
          begin: beginMatcher,
          end: endMatcher,
          content: contentMatcher,
          tag: Tags.punctuation,
        );

        expect(matcher, isA<WrappedMatcher>());
        expect(matcher.tag, equals(Tags.punctuation));

        final wrappedMatcher = matcher as WrappedMatcher;
        expect(wrappedMatcher.begin, equals(beginMatcher));
        expect(wrappedMatcher.end, equals(endMatcher));
        expect(wrappedMatcher.content, equals(contentMatcher));
        expect(wrappedMatcher.nestable, isFalse);
        expect(wrappedMatcher.literal, isTrue);
      });

      test('wrapped can be marked as not literal', () {
        final matcher = Matcher.wrapped(
          begin: Matcher.verbatim('('),
          end: Matcher.verbatim(')'),
          content: Matcher.regex(r'\w+'),
          literal: false,
        );

        expect((matcher as WrappedMatcher).literal, isFalse);
      });

      test('select creates SelectMatcher with RegExp', () {
        Matcher select(Match match) => Matcher.verbatim(match[0]!);

        final matcher = Matcher.select(r'#+', select);

        expect(matcher, isA<SelectMatcher>());
        expect(matcher.tag, isNull);

        final selectMatcher = matcher as SelectMatcher;
        expect(selectMatcher.pattern.pattern, equals(r'#+'));
        expect(selectMatcher.pattern.isUnicode, isTrue);
        expect(selectMatcher.select, equals(select));
      });

      test('options creates OptionsMatcher', () {
        final matchers = [
          Matcher.verbatim('if'),
          Matcher.verbatim('else'),
          Matcher.verbatim('while'),
        ];

        final matcher = Matcher.options(matchers, tag: Tags.controlKeyword);

        expect(matcher, isA<OptionsMatcher>());
        expect(matcher.tag, equals(Tags.controlKeyword));

        final optionsMatcher = matcher as OptionsMatcher;
        expect(optionsMatcher.matchers, equals(matchers));
      });

      test('include creates IncludeMatcher', () {
        Matcher generator() => Matcher.regex(r'\d+');

        final matcher = Matcher.include(generator, tag: Tags.literal);

        expect(matcher, isA<IncludeMatcher>());
        expect(matcher.tag, equals(Tags.literal));

        final includeMatcher = matcher as IncludeMatcher;
        expect(includeMatcher.matchGenerator, equals(generator));
      });

      test('include uses null as default tag', () {
        final matcher = Matcher.include(() => Matcher.regex(r'\d+'));
        expect(matcher.tag, isNull);
      });

      test('keywords creates OptionsMatcher with keyword matchers', () {
        final keywords = ['if', 'else', 'while'];
        final matcher = Matcher.keywords(keywords);

        expect(matcher, isA<OptionsMatcher>());

        final optionsMatcher = matcher as OptionsMatcher;
        expect(optionsMatcher.matchers.length, equals(3));

        for (var i = 0; i < keywords.length; i++) {
          final keywordMatcher = optionsMatcher.matchers[i];
          expect(keywordMatcher, isA<PatternMatcher>());

          final pattern = (keywordMatcher as PatternMatcher).pattern;
          expect(pattern, isA<RegExp>());
          expect((pattern as RegExp).pattern, equals('\\b${keywords[i]}\\b'));

          expect(keywordMatcher.tag, isA<Tag>());
          expect(keywordMatcher.tag!.id, equals(keywords[i]));
          expect(keywordMatcher.tag!.parent, equals(Tags.keyword));
        }
      });

      test('keywords uses custom baseTag', () {
        final keywords = ['true', 'false'];
        final matcher = Matcher.keywords(
          keywords,
          baseTag: Tags.booleanLiteral,
        );

        final optionsMatcher = matcher as OptionsMatcher;

        for (final keywordMatcher in optionsMatcher.matchers) {
          expect(keywordMatcher.tag!.parent, equals(Tags.booleanLiteral));
        }
      });

      test('builtInTypes creates OptionsMatcher with type matchers', () {
        final types = ['int', 'double', 'String'];
        final matcher = Matcher.builtInTypes(types);

        expect(matcher, isA<OptionsMatcher>());

        final optionsMatcher = matcher as OptionsMatcher;
        expect(optionsMatcher.matchers.length, equals(3));

        for (var i = 0; i < types.length; i++) {
          final typeMatcher = optionsMatcher.matchers[i];
          expect(typeMatcher, isA<PatternMatcher>());

          final pattern = (typeMatcher as PatternMatcher).pattern;
          expect(pattern, isA<RegExp>());
          expect((pattern as RegExp).pattern, equals('\\b${types[i]}\\b'));

          expect(typeMatcher.tag, equals(Tags.builtInType));
        }
      });

      test('builtInTypes uses custom tag', () {
        final types = ['void', 'null'];
        const customTag = Tag('custom-type');
        final matcher = Matcher.builtInTypes(types, tag: customTag);

        final optionsMatcher = matcher as OptionsMatcher;

        for (final typeMatcher in optionsMatcher.matchers) {
          expect(typeMatcher.tag, equals(customTag));
        }
      });
    });

    group('inheritance', () {
      test('tag property is inherited from base class', () {
        const tag = Tag('test-tag');

        final patternMatcher = Matcher.verbatim('test', tag: tag);
        expect(patternMatcher.tag, equals(tag));

        final captureMatcher = Matcher.capture(
          '',
          captures: [],
          tag: tag,
        );
        expect(captureMatcher.tag, equals(tag));
      });
    });
  });

  group('MatcherGrammar', () {
    test('is abstract base class', () {
      expect(TestMatcherGrammar.new, returnsNormally);
    });

    test('has required matchers getter', () {
      final grammar = TestMatcherGrammar();
      expect(grammar.matchers, isA<List<Matcher>>());
    });
  });
}

final class TestMatcherGrammar extends MatcherGrammar {
  @override
  List<Matcher> get matchers => [
    Matcher.verbatim('test'),
    Matcher.regex(r'\d+'),
  ];
}
