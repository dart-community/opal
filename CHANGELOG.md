## 0.4.1-wip

This release adds highlighting for 14 languages and data formats,
with a focus on schemas and interface definitions.

### New languages

**Serialization and messaging:**

- Add support for Protocol Buffers schemas (`protobuf`, `proto`).
- Add support for Protobuf Text Format
  (`textproto`, `txtpb`, `pbtxt`, `textpb`).
- Add support for FlatBuffers schemas (`flatbuffers`, `fbs`).
- Add support for Cap'n Proto schemas (`capnp`, `capnproto`).
- Add support for Apache Thrift IDL (`thrift`).

**Interfaces and APIs:**

- Add support for Android Interface Definition Language (`aidl`).
- Add support for Fuchsia Interface Definition Language (`fidl`).
- Add support for Mojom Interface Definition Language (`mojom`),
  used by Chromium.
- Add support for Web IDL (`webidl`).
- Add support for Smithy IDL (`smithy`).
- Add support for TypeSpec (`typespec`, `tsp`).

**Data and document schemas:**

- Add support for ASN.1 (`asn1`, `asn`).
- Add support for CDDL (`cddl`).
- Add support for RELAX NG Compact Syntax (`rnc`, `relaxng-compact`).

### Improvements to existing languages

- Add `rng` (RELAX NG) and `xsd` (XML Schema) as aliases for `xml`.
- Improve highlighting performance for several languages,
  such as `glsl`, `java`, `kotlin`, and `python`.
- Fix `defined?` in `ruby` being split into two tokens and
  names such as `define` being highlighted as keywords.

## 0.4.0

- Require Dart 3.12 or later.
- Add support for Bash and compatible shells (`bash`, `shell`, `sh`, `zsh`).
- Add support for the SCSS (`scss`) and the Sass indented syntax (`sass`).
- Improve the accuracy, recovery, and performance of `objective-c`
  highlighting (`objective-c`, `objectivec`, `obj-c`, `objc`).
- Fix the documented `objectivec` name not resolving to `objective-c`.
- Improve highlighting performance for most languages,
  such as `dart`, `typescript`, and `python`.
- Fix leading whitespace in `go` strings and runes
  being split from the rest of their content.
- Fix indented `markdown` list markers and
  indented `yaml` sequence entries not being recognized.

## 0.3.1

- Add support for Dockerfiles (`dockerfile`, `docker`, `containerfile`).
- Add support for CMake files (`cmake`, `CMakeLists.txt`).
- Add support for INI configuration files (`ini`).
- Add support for Java properties files
  (`properties`, `java-properties`, `javaproperties`, `jproperties`).
- Add support for C# (`csharp`, `cs`, `c#`, `c-sharp`).
- Add support for Rust (`rust`, `rs`).
- Add support for unified diffs and patches (`diff`, `patch`, `udiff`).
- Add a `MarkupTags.unchanged` tag for
  the unchanged context lines of diffs.
- Improve the accuracy and recovery of `groovy` highlighting
  (`groovy`, `gradle`, `gvy`, `Jenkinsfile`), including Groovy 6 syntax.
- Improve the accuracy and recovery of `html` highlighting.
- Improve the accuracy and recovery of `xml` highlighting.

## 0.3.0

- Add support for TOML 1.1 (`toml`).
- Add support for textual LLVM IR (`llvm`, `ll`, `llvm-ir`).
- Improve the accuracy and performance of `dart` highlighting.

## 0.2.6

- Require Dart 3.10 or later.
- Add basic support for Mermaid (`mermaid`, `mmd`),
  prioritizing flowcharts and sequence diagrams with
  partial support for other common diagram types.
- Improve the accuracy of `json` highlighting.
- Handle potential inline and block comments in `json`.
- Improve handling of `css` edge cases.

## 0.2.5

- Add initial, basic support for `go`.
- Add initial, flexible support for `css`.
- Add initial, basic support for `typescript` (or `ts`).
- Improve highlighting of modern ECMAScript syntax for `js`.
- Improve highlighting of Markdown (`markdown` and `md`).

## 0.2.4

- Add initial, basic support for `abnf` (Augmented Backus-Naur Form).
- Add initial, basic support for `bnf` (Backus-Naur Form).
- Add initial, basic support for `ebnf` (Extended Backus-Naur Form).
- Add a `Tags.grammarSource` tag to be used as
  the parent tag for grammar and syntactic metalanguages.

## 0.2.3

- Add initial, basic support for `python`.
- Improve support for flow-style productions in YAML.

## 0.2.2

- Add initial, basic support for `ruby`.
- Add initial, basic support for `glsl` (OpenGL Shading Language).

## 0.2.1

- Mark private property identifiers as private instead of special in Dart.

## 0.2.0

- Add basic, initial support for `c` and `cpp` (C++).
- Fix group counting when processing `Matcher.capture`.

## 0.1.1

- Add pub topics to the package.
- Add a basic example to the README.

## 0.1.0

- Implement initial support for `groovy` and `objective-c`.
- Improve support for `dart`, `java`, `json`, `kotlin`, `swift`, and `yaml`.
- Require Dart SDK version 3.9.0 or higher.

## 0.0.1

- In-progress, experimental release for `package:opal` with support for
  parsing strings from textual programming languages and data formats to
  lists of tokens, often for syntax highlighting.
