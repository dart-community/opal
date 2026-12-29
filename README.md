Dart package with basic support for tokenization and syntax highlighting of
various programming languages and data formats.

This package is currently experimental, not fully tested, and
is still subject to large, potentially breaking changes.

## Installation

To use `package:opal` and access its language tokenization support,
first add it as a dependency in your `pubspec.yaml` file:

```shell
dart pub add opal
```

## Usage

The package contains one library:

- `package:opal/opal.dart`

### Tokenize code from a known language

To tokenize text with a known language that has built-in support,
access the language from `BuiltInLanguages`:

```dart
import 'dart:convert';

import 'package:opal/opal.dart';

void main() {
  final dart = BuiltInLanguages.dart;
  final tokens = dart.tokenize(
    const LineSplitter().convert('''
void main() {
  print('hi!');
}
'''),
  );

  print(tokens);
}
```

### Supported languages

The following languages are currently supported with
the specified default and alternative IDs:

- ABNF (`abnf`)
- Android Interface Definition Language (`aidl`)
- Apache Thrift IDL (`thrift`)
- ASN.1 (`asn1`, `asn`)
- Bash (`bash`, `shell`, `sh`, `zsh`)
- BNF (`bnf`)
- C (`c`)
- C++ (`cpp`)
- C# (`csharp`, `cs`, `c#`, `c-sharp`)
- Cap'n Proto schemas (`capnp`, `capnproto`)
- CDDL (`cddl`)
- CMake (`cmake`, `CMakeLists.txt`)
- CSS (`css`)
- Dart (`dart`)
- Diff (`diff`, `patch`, `udiff`)
- Dockerfile (`dockerfile`, `docker`, `containerfile`)
- EBNF (`ebnf`)
- FIDL (`fidl`)
- FlatBuffers schemas (`flatbuffers`, `fbs`)
- GLSL (`glsl`, `frag`, `vert`, `geom`, `comp`)
- Go (`go`, `golang`)
- Groovy (`groovy`, `gradle`, `gvy`, `Jenkinsfile`)
- HTML (`html`)
- INI (`ini`)
- Java (`java`)
- Java Properties (`properties`, `java-properties`, `javaproperties`, `jproperties`)
- JavaScript (`javascript`, `js`)
- JSON (`json`)
- Kotlin (`kotlin`, `kt`)
- LLVM IR (`llvm`, `ll`, `llvm-ir`; textual `.ll` format, excluding binary bitcode)
- Markdown (`markdown`, `md`)
- Mermaid (`mermaid`, `mmd`)
- Mojom Interface Definition Language (`mojom`)
- Objective-C (`objective-c`, `objectivec`, `obj-c`, `objc`)
- Protocol Buffers schemas (`protobuf`, `proto`)
- Protobuf Text Format (`textproto`, `txtpb`, `pbtxt`, `textpb`)
- Python (`python`, `py`)
- RELAX NG Compact Syntax (`rnc`, `relaxng-compact`)
- Ruby (`ruby`, `rb`)
- Rust (`rust`, `rs`)
- Sass (`sass`)
- SCSS (`scss`)
- Smithy IDL (`smithy`)
- Swift (`swift`)
- Text (`text`, `plaintext`, `none`, `txt`)
- TOML (`toml`; TOML 1.1)
- TypeScript (`typescript`, `ts`; excluding TSX/JSX)
- TypeSpec (`typespec`, `tsp`)
- Web IDL (`webidl`)
- XML (`xml`, `xhtml`, `rng` for RELAX NG, `xsd` for XML Schema)
- YAML (`yaml`, `yml`)
