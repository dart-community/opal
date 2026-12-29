import 'package:meta/meta.dart';

import 'language.dart';
import 'language/abnf.dart';
import 'language/aidl.dart';
import 'language/asn1.dart';
import 'language/bash.dart';
import 'language/bnf.dart';
import 'language/c.dart';
import 'language/c_plus_plus.dart';
import 'language/c_sharp.dart';
import 'language/capn_proto.dart';
import 'language/cddl.dart';
import 'language/cmake.dart';
import 'language/css.dart';
import 'language/dart.dart';
import 'language/diff.dart';
import 'language/dockerfile.dart';
import 'language/ebnf.dart';
import 'language/fidl.dart';
import 'language/flatbuffers.dart';
import 'language/glsl.dart';
import 'language/go.dart';
import 'language/groovy.dart';
import 'language/html.dart';
import 'language/ini.dart';
import 'language/java.dart';
import 'language/js.dart';
import 'language/json.dart';
import 'language/kotlin.dart';
import 'language/llvm.dart';
import 'language/markdown.dart';
import 'language/mermaid.dart';
import 'language/mojom.dart';
import 'language/objective_c.dart';
import 'language/properties.dart';
import 'language/protobuf.dart';
import 'language/python.dart';
import 'language/relax_ng.dart';
import 'language/ruby.dart';
import 'language/rust.dart';
import 'language/sass.dart';
import 'language/scss.dart';
import 'language/smithy.dart';
import 'language/swift.dart';
import 'language/text.dart';
import 'language/text_proto.dart';
import 'language/thrift.dart';
import 'language/toml.dart';
import 'language/typescript.dart';
import 'language/typespec.dart';
import 'language/web_idl.dart';
import 'language/xml.dart';
import 'language/yaml.dart';
import 'matcher_language.dart';
import 'tag.dart';

/// A namespace containing the [Language] implementations
/// for the languages with built-in support by the package.
abstract final class BuiltInLanguages {
  /// A collection of all built-in languages.
  @useResult
  static final List<Language> all = [
    abnf,
    aidl,
    asn1,
    bash,
    bnf,
    c,
    cPlusPlus,
    cSharp,
    capnProto,
    cddl,
    cmake,
    css,
    dart,
    diff,
    dockerfile,
    ebnf,
    fidl,
    flatBuffers,
    glsl,
    go,
    groovy,
    html,
    ini,
    java,
    js,
    json,
    kotlin,
    llvm,
    markdown,
    mermaid,
    mojom,
    objectiveC,
    properties,
    protobuf,
    python,
    rnc,
    ruby,
    rust,
    sass,
    scss,
    smithy,
    swift,
    text,
    textProto,
    thrift,
    toml,
    typescript,
    typeSpec,
    webIdl,
    xml,
    yaml,
  ];

  /// A tokenizing language implementation for the
  /// Augmented Backus-Naur Form (ABNF) syntactic metalanguage.
  static final Language abnf = MatcherLanguage(
    name: 'abnf',
    grammar: const AbnfGrammar(),
    baseTag: const Tag('abnf', parent: Tags.grammarSource),
  );

  /// A tokenizing language implementation for AIDL
  /// (Android Interface Definition Language).
  static final Language aidl = MatcherLanguage(
    name: 'aidl',
    grammar: const AidlGrammar(),
    baseTag: const Tag('aidl', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for ASN.1
  /// (Abstract Syntax Notation One).
  static final Language asn1 = MatcherLanguage(
    name: 'asn1',
    grammar: const Asn1Grammar(),
    baseTag: const Tag('asn1', parent: Tags.grammarSource),
  );

  /// A tokenizing language implementation for Bash and compatible Unix shells,
  /// including POSIX `sh` and Zsh.
  static final Language bash = MatcherLanguage(
    name: 'bash',
    grammar: const BashGrammar(),
    baseTag: const Tag('bash', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the
  /// Backus-Naur Form (BNF) syntactic metalanguage.
  ///
  /// For other specified variants, see [abnf] and [ebnf].
  static final Language bnf = MatcherLanguage(
    name: 'bnf',
    grammar: const BnfGrammar(),
    baseTag: const Tag('bnf', parent: Tags.grammarSource),
  );

  /// A tokenizing language implementation for the C programming language.
  static final Language c = MatcherLanguage(
    name: 'c',
    grammar: const CGrammar(),
    baseTag: const Tag('c', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the C++ programming language.
  static final Language cPlusPlus = MatcherLanguage(
    name: 'cpp',
    grammar: const CPlusPlusGrammar(),
    baseTag: const Tag('cpp', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the C# programming language.
  static final Language cSharp = MatcherLanguage(
    name: 'csharp',
    grammar: const CSharpGrammar(),
    baseTag: const Tag('csharp', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for Cap'n Proto schemas (`.capnp`).
  static final Language capnProto = MatcherLanguage(
    name: 'capnp',
    grammar: const CapnProtoGrammar(),
    baseTag: const Tag('capnp', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for
  /// CDDL (Concise Data Definition Language) schemas for CBOR and JSON data.
  static final Language cddl = MatcherLanguage(
    name: 'cddl',
    grammar: const CddlGrammar(),
    baseTag: const Tag('cddl', parent: Tags.grammarSource),
  );

  /// A tokenizing language implementation for
  /// CMake listfiles (`CMakeLists.txt`) and `.cmake` scripts and modules.
  static final Language cmake = MatcherLanguage(
    name: 'cmake',
    grammar: const CMakeGrammar(),
    baseTag: const Tag('cmake', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for CSS (Cascading Style Sheets).
  static final Language css = MatcherLanguage(
    name: 'css',
    grammar: const CssGrammar(),
    baseTag: const Tag('css', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the Dart programming language.
  static final Language dart = MatcherLanguage(
    name: 'dart',
    grammar: const DartGrammar(),
    baseTag: const Tag('dart', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for unified diffs and patches,
  /// including those created by `git diff` and `git format-patch`.
  static const Language diff = DiffLanguage();

  /// A tokenizing language implementation for Dockerfiles and Containerfiles.
  static final Language dockerfile = MatcherLanguage(
    name: 'dockerfile',
    grammar: const DockerfileGrammar(),
    baseTag: const Tag('dockerfile', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the
  /// Extended Backus-Naur Form (EBNF) syntactic metalanguage.
  static final Language ebnf = MatcherLanguage(
    name: 'ebnf',
    grammar: const EbnfGrammar(),
    baseTag: const Tag('ebnf', parent: Tags.grammarSource),
  );

  /// A tokenizing language implementation for FIDL
  /// (Fuchsia Interface Definition Language).
  static final Language fidl = MatcherLanguage(
    name: 'fidl',
    grammar: const FidlGrammar(),
    baseTag: const Tag('fidl', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for FlatBuffers schemas (`.fbs`).
  static final Language flatBuffers = MatcherLanguage(
    name: 'flatbuffers',
    grammar: const FlatBuffersGrammar(),
    baseTag: const Tag('flatbuffers', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the GLSL shading language.
  static final Language glsl = MatcherLanguage(
    name: 'glsl',
    grammar: const GlslGrammar(),
    baseTag: const Tag('glsl', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the Go programming language.
  static final Language go = MatcherLanguage(
    name: 'go',
    grammar: const GoGrammar(),
    baseTag: const Tag('go', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the Groovy programming language.
  static final Language groovy = MatcherLanguage(
    name: 'groovy',
    grammar: const GroovyGrammar(),
    baseTag: const Tag('groovy', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for HTML.
  static final Language html = MatcherLanguage(
    name: 'html',
    grammar: const HtmlGrammar(),
    baseTag: const Tag('html', parent: Tags.markupSource),
  );

  /// A tokenizing language implementation for INI configuration files.
  static const Language ini = IniLanguage();

  /// A tokenizing language implementation for the Java programming language.
  static final Language java = MatcherLanguage(
    name: 'java',
    grammar: const JavaGrammar(),
    baseTag: const Tag('java', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for JavaScript.
  static final Language js = MatcherLanguage(
    name: 'js',
    grammar: const JSGrammar(),
    baseTag: const Tag('js', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the JSON data format.
  static final Language json = MatcherLanguage(
    name: 'json',
    grammar: const JsonGrammar(),
    baseTag: const Tag('json', parent: Tags.dataSource),
  );

  /// A tokenizing language implementation for the Kotlin programming language.
  static final Language kotlin = MatcherLanguage(
    name: 'kotlin',
    grammar: const KotlinGrammar(),
    baseTag: const Tag('kotlin', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for textual LLVM IR (`.ll`).
  static final Language llvm = MatcherLanguage(
    name: 'llvm',
    grammar: const LlvmGrammar(),
    baseTag: const Tag('llvm', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for Markdown.
  static final Language markdown = MatcherLanguage(
    name: 'markdown',
    grammar: const MarkdownGrammar(),
    baseTag: const Tag('markdown', parent: Tags.markupSource),
  );

  /// A tokenizing language implementation for common Mermaid diagrams.
  static final Language mermaid = MatcherLanguage(
    name: 'mermaid',
    grammar: const MermaidGrammar(),
    baseTag: const Tag('mermaid', parent: Tags.markupSource),
  );

  /// A tokenizing language implementation for Mojom,
  /// the language that Chromium uses to define its Mojo IPC interfaces.
  static final Language mojom = MatcherLanguage(
    name: 'mojom',
    grammar: const MojomGrammar(),
    baseTag: const Tag('mojom', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for Objective-C.
  static final Language objectiveC = MatcherLanguage(
    name: 'objective-c',
    grammar: const ObjectiveCGrammar(),
    baseTag: const Tag('objective-c', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for Java `.properties` files.
  static const Language properties = PropertiesLanguage();

  /// A tokenizing language implementation for Protocol Buffers schemas
  /// written in `proto2`, `proto3`, or Editions 2023 and 2024.
  ///
  /// For messages written in Protobuf Text Format, use [textProto].
  static final Language protobuf = MatcherLanguage(
    name: 'protobuf',
    grammar: const ProtobufGrammar(),
    baseTag: const Tag('protobuf', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the Python programming language.
  static final Language python = MatcherLanguage(
    name: 'python',
    grammar: const PythonGrammar(),
    baseTag: const Tag('python', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for
  /// RELAX NG schemas written in the compact syntax (`.rnc`).
  ///
  /// For schemas written in the XML syntax (`.rng`), use [xml].
  static final Language rnc = MatcherLanguage(
    name: 'rnc',
    grammar: const RelaxNgGrammar(),
    baseTag: const Tag('rnc', parent: Tags.grammarSource),
  );

  /// A tokenizing language implementation for the Ruby programming language.
  static final Language ruby = MatcherLanguage(
    name: 'ruby',
    grammar: const RubyGrammar(),
    baseTag: const Tag('ruby', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the Rust programming language.
  static final Language rust = MatcherLanguage(
    name: 'rust',
    grammar: const RustGrammar(),
    baseTag: const Tag('rust', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for Sass (indented syntax).
  static final Language sass = MatcherLanguage(
    name: 'sass',
    grammar: const SassGrammar(),
    baseTag: const Tag('sass', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for SCSS.
  static final Language scss = MatcherLanguage(
    name: 'scss',
    grammar: const ScssGrammar(),
    baseTag: const Tag('scss', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for Smithy IDL.
  static final Language smithy = MatcherLanguage(
    name: 'smithy',
    grammar: const SmithyGrammar(),
    baseTag: const Tag('smithy', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the Swift programming language.
  static final Language swift = MatcherLanguage(
    name: 'swift',
    grammar: const SwiftGrammar(),
    baseTag: const Tag('swift', parent: Tags.codeSource),
  );

  /// A [Language] for textual content that
  /// passes through each line as a single token.
  static const Language text = TextLanguage();

  /// A tokenizing language implementation for Protobuf Text Format messages,
  /// such as those in `.txtpb` and `.textproto` files.
  ///
  /// For the schemas that define these messages, use [protobuf].
  static final Language textProto = MatcherLanguage(
    name: 'textproto',
    grammar: const TextProtoGrammar(),
    baseTag: const Tag('textproto', parent: Tags.dataSource),
  );

  /// A tokenizing language implementation for Apache Thrift IDL files.
  static final Language thrift = MatcherLanguage(
    name: 'thrift',
    grammar: const ThriftGrammar(),
    baseTag: const Tag('thrift', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the TOML 1.1 data format.
  static final Language toml = MatcherLanguage(
    name: 'toml',
    grammar: const TomlGrammar(),
    baseTag: const Tag('toml', parent: Tags.dataSource),
  );

  /// A tokenizing language implementation for TypeScript.
  static final Language typescript = MatcherLanguage(
    name: 'typescript',
    grammar: const TypeScriptGrammar(),
    baseTag: const Tag('typescript', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for TypeSpec (`.tsp`),
  /// a language for designing APIs and the data they exchange.
  static final Language typeSpec = MatcherLanguage(
    name: 'typespec',
    grammar: const TypeSpecGrammar(),
    baseTag: const Tag('typespec', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for Web IDL,
  /// the language that web standards use to define their APIs.
  static final Language webIdl = MatcherLanguage(
    name: 'webidl',
    grammar: const WebIdlGrammar(),
    baseTag: const Tag('webidl', parent: Tags.codeSource),
  );

  /// A tokenizing language implementation for the XML data format.
  static final Language xml = MatcherLanguage(
    name: 'xml',
    grammar: const XmlGrammar(),
    baseTag: const Tag('xml', parent: Tags.markupSource),
  );

  /// A tokenizing language implementation for the YAML data format.
  static final Language yaml = MatcherLanguage(
    name: 'yaml',
    grammar: const YamlGrammar(),
    baseTag: const Tag('yaml', parent: Tags.dataSource),
  );
}
