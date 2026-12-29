import 'package:opal/opal.dart';
import 'package:test/test.dart';

void main() {
  group('LanguageRegistry', () {
    group('empty factory', () {
      test('creates an empty registry', () {
        const registry = LanguageRegistry.empty();

        expect(registry['dart'], isNull);
        expect(registry['yaml'], isNull);
        expect(registry['unknown'], isNull);
      });
    });

    group('withDefaults factory', () {
      late LanguageRegistry registry;

      setUp(() {
        registry = LanguageRegistry.withDefaults();
      });

      test('includes AIDL', () {
        for (final name in ['aidl', 'AIDL', ' aidl ']) {
          expect(registry[name], same(BuiltInLanguages.aidl));
        }
        expect(BuiltInLanguages.aidl.name, 'aidl');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.aidl));
      });

      test('includes ASN.1 and its alias', () {
        for (final name in ['asn1', 'asn', 'ASN1', ' Asn ']) {
          expect(registry[name], same(BuiltInLanguages.asn1));
        }
        expect(BuiltInLanguages.asn1.name, 'asn1');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.asn1));
      });

      test('includes bash language and fallbacks', () {
        for (final name in [
          'bash',
          'shell',
          'sh',
          'zsh',
          'BASH',
          ' Shell ',
          ' ZSH ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.bash));
        }
        expect(BuiltInLanguages.bash.name, 'bash');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.bash));
      });

      test('includes dart language', () {
        final language = registry['dart'];
        expect(language, isNotNull);
        expect(language, same(BuiltInLanguages.dart));
        expect(language?.name, equals('dart'));
      });

      test('includes yaml language', () {
        final language = registry['yaml'];
        expect(language, isNotNull);
        expect(language, same(BuiltInLanguages.yaml));
        expect(language?.name, equals('yaml'));
      });

      test('includes go language and fallback', () {
        expect(registry['go'], same(BuiltInLanguages.go));
        expect(registry['golang'], same(BuiltInLanguages.go));
        expect(registry['GO'], same(BuiltInLanguages.go));
      });

      test('includes groovy language and fallbacks', () {
        for (final name in [
          'groovy',
          'gradle',
          'gvy',
          'Jenkinsfile',
          'GROOVY',
          ' Gradle ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.groovy));
        }
        expect(BuiltInLanguages.groovy.name, 'groovy');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.groovy));
      });

      test('includes typescript language and fallback', () {
        expect(registry['typescript'], same(BuiltInLanguages.typescript));
        expect(registry['ts'], same(BuiltInLanguages.typescript));
        expect(registry['typescript'], isNot(same(BuiltInLanguages.js)));
        expect(registry['ts'], isNot(same(BuiltInLanguages.js)));
      });

      test('includes TypeSpec and its alias', () {
        for (final name in ['typespec', 'tsp', 'TypeSpec', ' TSP ']) {
          expect(registry[name], same(BuiltInLanguages.typeSpec));
        }
        expect(BuiltInLanguages.typeSpec.name, 'typespec');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.typeSpec));
      });

      test('includes C# language and fallbacks', () {
        for (final name in [
          'csharp',
          'cs',
          'c#',
          'c-sharp',
          'CSharp',
          ' CS ',
          ' C# ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.cSharp));
        }
        expect(BuiltInLanguages.cSharp.name, 'csharp');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.cSharp));
      });

      test('includes Cap\'n Proto schemas and fallback', () {
        for (final name in ['capnp', 'capnproto', 'CAPNP', ' CapnProto ']) {
          expect(registry[name], same(BuiltInLanguages.capnProto));
        }
        expect(BuiltInLanguages.capnProto.name, 'capnp');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.capnProto));
      });

      test('includes CDDL', () {
        for (final name in ['cddl', 'CDDL', ' cddl ']) {
          expect(registry[name], same(BuiltInLanguages.cddl));
        }
        expect(BuiltInLanguages.cddl.name, 'cddl');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.cddl));
      });

      test('includes CMake and its listfile name', () {
        for (final name in [
          'cmake',
          'CMake',
          'CMakeLists.txt',
          ' CMAKELISTS.TXT ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.cmake));
        }
        expect(BuiltInLanguages.cmake.name, 'cmake');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.cmake));
        expect(registry['txt'], same(BuiltInLanguages.text));
      });

      test('includes diff language and fallbacks', () {
        for (final name in ['diff', 'patch', 'udiff', 'DIFF', ' Patch ']) {
          expect(registry[name], same(BuiltInLanguages.diff));
        }
        expect(BuiltInLanguages.diff.name, 'diff');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.diff));
      });

      test('includes Dockerfile and its aliases', () {
        for (final name in [
          'dockerfile',
          'Dockerfile',
          'docker',
          ' Containerfile ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.dockerfile));
        }
        expect(BuiltInLanguages.dockerfile.name, 'dockerfile');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.dockerfile));
      });

      test('includes FlatBuffers schemas and fallback', () {
        for (final name in ['flatbuffers', 'fbs', 'FlatBuffers', ' FBS ']) {
          expect(registry[name], same(BuiltInLanguages.flatBuffers));
        }
        expect(BuiltInLanguages.flatBuffers.name, 'flatbuffers');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.flatBuffers));
      });

      test('includes css language', () {
        expect(registry['css'], same(BuiltInLanguages.css));
        expect(registry['CSS'], same(BuiltInLanguages.css));
        expect(registry[' css '], same(BuiltInLanguages.css));
        expect(BuiltInLanguages.css.name, equals('css'));
      });

      test('includes fidl language', () {
        for (final name in ['fidl', 'FIDL', ' fidl ']) {
          expect(registry[name], same(BuiltInLanguages.fidl));
        }
        expect(BuiltInLanguages.fidl.name, 'fidl');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.fidl));
      });

      test('includes html language', () {
        for (final name in ['html', 'HTML', ' html ']) {
          expect(registry[name], same(BuiltInLanguages.html));
        }
        expect(BuiltInLanguages.html.name, 'html');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.html));
      });

      test('includes ini language', () {
        expect(registry['ini'], same(BuiltInLanguages.ini));
        expect(registry[' INI '], same(BuiltInLanguages.ini));
        expect(BuiltInLanguages.ini.name, 'ini');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.ini));
      });

      test('includes mermaid language and fallback', () {
        for (final name in ['mermaid', 'mmd', 'MERMAID', ' MMD ']) {
          expect(registry[name], same(BuiltInLanguages.mermaid));
        }
        expect(BuiltInLanguages.mermaid.name, 'mermaid');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.mermaid));
      });

      test('includes Mojom', () {
        for (final name in ['mojom', 'MOJOM', ' Mojom ']) {
          expect(registry[name], same(BuiltInLanguages.mojom));
        }
        expect(BuiltInLanguages.mojom.name, 'mojom');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.mojom));
      });

      test('includes llvm language and fallbacks', () {
        for (final name in ['llvm', 'll', 'llvm-ir', 'LLVM', ' LL ']) {
          expect(registry[name], same(BuiltInLanguages.llvm));
        }
        expect(BuiltInLanguages.llvm.name, 'llvm');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.llvm));
        expect(registry['bc'], isNull);
        expect(registry['bitcode'], isNull);
      });

      test('includes toml language', () {
        for (final name in ['toml', 'TOML', ' toml ']) {
          expect(registry[name], same(BuiltInLanguages.toml));
        }
        expect(BuiltInLanguages.toml.name, 'toml');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.toml));
      });

      test('includes properties language and fallbacks', () {
        for (final name in [
          'properties',
          'java-properties',
          'javaproperties',
          'jproperties',
          'PROPERTIES',
          ' Java-Properties ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.properties));
        }
        expect(BuiltInLanguages.properties.name, 'properties');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.properties));
      });

      test('includes protobuf language and fallback', () {
        for (final name in ['protobuf', 'proto', 'PROTOBUF', ' Proto ']) {
          expect(registry[name], same(BuiltInLanguages.protobuf));
        }
        expect(BuiltInLanguages.protobuf.name, 'protobuf');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.protobuf));
      });

      test('includes RELAX NG Compact Syntax and fallback', () {
        for (final name in [
          'rnc',
          'relaxng-compact',
          'RNC',
          ' RelaxNG-Compact ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.rnc));
        }
        expect(BuiltInLanguages.rnc.name, 'rnc');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.rnc));
      });

      test('includes textproto language and fallbacks', () {
        for (final name in [
          'textproto',
          'txtpb',
          'pbtxt',
          'textpb',
          'TEXTPROTO',
          ' PbTxt ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.textProto));
        }
        expect(BuiltInLanguages.textProto.name, 'textproto');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.textProto));
      });

      test('includes Apache Thrift IDL', () {
        for (final name in ['thrift', 'THRIFT', ' Thrift ']) {
          expect(registry[name], same(BuiltInLanguages.thrift));
        }
        expect(BuiltInLanguages.thrift.name, 'thrift');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.thrift));
      });

      test('includes rust language and fallback', () {
        for (final name in ['rust', 'rs', 'RUST', ' RS ']) {
          expect(registry[name], same(BuiltInLanguages.rust));
        }
        expect(BuiltInLanguages.rust.name, 'rust');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.rust));
      });

      test('includes sass and scss languages', () {
        for (final name in ['sass', 'SASS', ' sass ']) {
          expect(registry[name], same(BuiltInLanguages.sass));
        }
        for (final name in ['scss', 'SCSS', ' scss ']) {
          expect(registry[name], same(BuiltInLanguages.scss));
        }
        expect(BuiltInLanguages.sass.name, 'sass');
        expect(BuiltInLanguages.scss.name, 'scss');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.sass));
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.scss));
        expect(BuiltInLanguages.sass, isNot(same(BuiltInLanguages.scss)));
      });

      test('includes Smithy IDL', () {
        for (final name in ['smithy', 'SMITHY', ' Smithy ']) {
          expect(registry[name], same(BuiltInLanguages.smithy));
        }
        expect(BuiltInLanguages.smithy.name, 'smithy');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.smithy));
      });

      test('includes objective-c language and fallbacks', () {
        for (final name in [
          'objective-c',
          'objectivec',
          'objc',
          'obj-c',
          'OBJECTIVE-C',
          ' ObjC ',
          ' Obj-C ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.objectiveC));
        }
        expect(BuiltInLanguages.objectiveC.name, 'objective-c');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.objectiveC));
      });

      test('includes Web IDL', () {
        for (final name in ['webidl', 'WEBIDL', ' WebIDL ']) {
          expect(registry[name], same(BuiltInLanguages.webIdl));
        }
        expect(BuiltInLanguages.webIdl.name, 'webidl');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.webIdl));
      });

      test('includes xml language and fallbacks', () {
        for (final name in [
          'xml',
          'xhtml',
          'rng',
          'xsd',
          'XML',
          ' XHTML ',
          ' RNG ',
          ' XSD ',
        ]) {
          expect(registry[name], same(BuiltInLanguages.xml));
        }
        expect(BuiltInLanguages.xml.name, 'xml');
        expect(BuiltInLanguages.all, contains(BuiltInLanguages.xml));
      });

      test('returns null for unknown language', () {
        expect(registry['unknown'], isNull);
        expect(registry['perl'], isNull);
        expect(registry['cobol'], isNull);
      });

      test('is case insensitive', () {
        expect(registry['DART'], same(BuiltInLanguages.dart));
        expect(registry['Dart'], same(BuiltInLanguages.dart));
        expect(registry['dArT'], same(BuiltInLanguages.dart));
        expect(registry['YAML'], same(BuiltInLanguages.yaml));
      });

      test('trims whitespace', () {
        expect(registry[' dart '], same(BuiltInLanguages.dart));
        expect(registry['\tdart\n'], same(BuiltInLanguages.dart));
        expect(registry['  yaml  '], same(BuiltInLanguages.yaml));
      });

      test('includes fallback mappings by default', () {
        expect(registry['yml'], same(BuiltInLanguages.yaml));
        expect(registry['javascript'], same(BuiltInLanguages.js));
        expect(registry['ts'], same(BuiltInLanguages.typescript));
      });
    });

    group('of factory', () {
      test(
        'creates empty registry when no languages and includeDefaults is false',
        () {
          final registry = LanguageRegistry.of({});

          expect(registry['dart'], isNull);
          expect(registry['yaml'], isNull);
        },
      );

      test(
        'includes only provided languages when includeDefaults is false',
        () {
          const customLanguage = _TestLanguage('custom');
          final registry = LanguageRegistry.of([customLanguage]);

          expect(registry['custom'], same(customLanguage));
          expect(registry['dart'], isNull);
          expect(registry['yaml'], isNull);
        },
      );

      test(
        'includes both default and provided languages when '
        'includeDefaults is true',
        () {
          const customLanguage = _TestLanguage('custom');
          final registry = LanguageRegistry.of(
            [customLanguage],
            includeDefaults: true,
          );

          expect(registry['custom'], same(customLanguage));
          expect(registry['dart'], same(BuiltInLanguages.dart));
          expect(registry['yaml'], same(BuiltInLanguages.yaml));
        },
      );

      test('provided languages override default languages', () {
        const customDart = _TestLanguage('dart');
        final registry = LanguageRegistry.of(
          [customDart],
          includeDefaults: true,
        );

        expect(registry['dart'], same(customDart));
        expect(registry['dart'], isNot(same(BuiltInLanguages.dart)));
        expect(registry['yaml'], same(BuiltInLanguages.yaml));
      });

      test('includes fallback mappings when provided', () {
        final registry = LanguageRegistry.of(
          {},
          includeDefaults: true,
          fallbackLanguageNames: {'yml': 'yaml'},
        );

        expect(registry['yml'], same(BuiltInLanguages.yaml));
        expect(registry['yaml'], same(BuiltInLanguages.yaml));
      });

      test(
        'includes default fallback mappings when includeDefaults is true',
        () {
          final registry = LanguageRegistry.of(
            {},
            includeDefaults: true,
            fallbackLanguageNames: {},
          );

          // Test the yml -> yaml fallback from the provided defaults.
          expect(registry['yml'], same(BuiltInLanguages.yaml));
          expect(registry['javascript'], same(registry['js']));
          expect(registry['typescript'], same(BuiltInLanguages.typescript));
          expect(registry['ts'], same(BuiltInLanguages.typescript));
        },
      );

      test(
        'does not include default fallback mappings when '
        'includeDefaults is false',
        () {
          final registry = LanguageRegistry.of(
            {},
            includeDefaults: false,
            fallbackLanguageNames: {},
          );

          expect(registry['yml'], isNull);
          expect(registry['javascript'], isNull);
          expect(registry['typescript'], isNull);
          expect(registry['ts'], isNull);
        },
      );

      test('custom fallback mappings override default ones', () {
        const customYaml = _TestLanguage('custom-yaml');
        final registry = LanguageRegistry.of(
          [customYaml],
          includeDefaults: true,
          fallbackLanguageNames: {'yml': 'custom-yaml'},
        );

        expect(registry['yml'], same(customYaml));
        expect(registry['yml'], isNot(same(BuiltInLanguages.yaml)));
      });
    });

    group('operator []', () {
      test('returns language for exact match', () {
        const dart = _TestLanguage('dart');
        const yaml = _TestLanguage('yaml');
        final registry = LanguageRegistry.of([dart, yaml]);

        expect(registry['dart'], same(dart));
        expect(registry['yaml'], same(yaml));
      });

      test('is case insensitive', () {
        const language = _TestLanguage('language');
        final registry = LanguageRegistry.of([language]);

        expect(registry['LANGUAGE'], same(language));
        expect(registry['Language'], same(language));
        expect(registry['lAnGuAgE'], same(language));
      });

      test('trims whitespace', () {
        const language = _TestLanguage('language');
        final registry = LanguageRegistry.of([language]);

        expect(registry[' language'], same(language));
        expect(registry['language '], same(language));
        expect(registry[' language '], same(language));
        expect(registry['\tlanguage\n'], same(language));
      });

      test('uses fallback mappings', () {
        const yaml = _TestLanguage('yaml');
        final registry = LanguageRegistry.of(
          [yaml],
          fallbackLanguageNames: {'yml': 'yaml'},
        );

        expect(registry['yml'], same(yaml));
        expect(registry['YML'], same(yaml));
        expect(registry[' yml '], same(yaml));
      });

      test('returns null when fallback target does not exist', () {
        final registry = LanguageRegistry.of(
          {},
          fallbackLanguageNames: {'yml': 'yaml'},
        );

        expect(registry['yml'], isNull);
      });

      test('handles chained fallbacks', () {
        const targetLanguage = _TestLanguage('target');
        final registry = LanguageRegistry.of(
          [targetLanguage],
          fallbackLanguageNames: {
            'alias1': 'alias2',
            'alias2': 'target',
          },
        );

        expect(registry['alias1'], same(targetLanguage));
        expect(registry['alias2'], same(targetLanguage));
        expect(registry['target'], same(targetLanguage));
      });

      test('returns null for circular fallbacks', () {
        final registry = LanguageRegistry.of(
          {},
          fallbackLanguageNames: {
            'a': 'b',
            'b': 'a',
          },
        );

        expect(registry['a'], isNull);
        expect(registry['b'], isNull);
      });
    });

    group('const behavior', () {
      test('empty registry is const constructible', () {
        const registry = LanguageRegistry.empty();
        expect(registry, isA<LanguageRegistry>());
      });
    });
  });
}

final class _TestLanguage extends Language {
  const _TestLanguage(super.name);

  @override
  List<List<TaggedToken>> tokenize(List<String> content, {Uri? sourceFile}) {
    throw UnimplementedError('Test language');
  }
}
