# ToLooks

- [ ] **1. Asynchronous Encoding Throughput Optimizations & Pre-Async Flush Validation Across Serializers**
  - **Idea**: Systematically maximize throughput, eliminate unneeded `Future` allocations on synchronous fast paths, and audit/validate deterministic pre-async flushes across all encoders (`jsonEncodeAsync`, `jsonlEncodeAsync`, `csvEncodeAsync`, `csvEncodeBatchAsync`, `jsonlEncodeBatchAsync`).
  - **Context**: In streaming pipelines, large collections are frequently serialized where the majority of rows, objects, or fields are already in memory and synchronous. Previous implementations awaited every element, allocating a `Future` per item and repeatedly context-switching across event loop turns. Additionally, when encoders buffer output in memory (via `BufferedStringSink`), failing to flush before an asynchronous pause (`await`) starves downstream consumers. We initiated a multi-phase optimization effort:
    - [x] Landed PR #336: Enhanced `iterateStreamOrIterable` to return a nullable `Future<void>?`, allowing synchronous collections to complete without allocating a `Future` or yielding to the event loop.
    - [x] Landed PR #337: Synchronous row fast path and pre-async flush in `csvEncodeAsync`.
    - [x] Landed: Write batching via `BufferedStringSink` in `jsonlEncodeAsync`.
    - [ ] In Review (PR #339): Synchronous fast path and comprehensive pre-async flush for primitives, maps, and iterables in `jsonEncodeAsync`.
  - **Investigation**:
    1. *Comprehensive Pre-Async Flush Audit across Encoders*:
       - **JSON (`jsonEncodeAsync`)**:
         - [x] Pre-async flush before awaiting nested `Future` values.
         - [x] Pre-async flush before awaiting `Future` map keys (`resumeMapFromKeyAsync`).
         - [x] Pre-async flush before awaiting `Future` map values (`resumeMapFromValueAsync`).
         - [x] Pre-async flush before awaiting child items when resuming `Iterable` traversal (`resumeIterableAsync`).
         - [x] Pre-async flush before awaiting incoming stream events in `Stream` arrays (`encodeStreamAsync`).
         - [x] Pre-async flush before awaiting `AsyncJsonWritable.writeJsonAsync`.
         - [x] Pre-async flush before awaiting async `toJson()` results.
       - **CSV (`csvEncodeAsync`, `csvEncodeBatchAsync`)**:
         - [x] Pre-async flush before awaiting row-level `Future`s (`rawRow is Future`, `toCsv() is Future`).
         - [x] Pre-async flush before awaiting cell-level `Future`s within a row (`writeRemainingCellsAsync`).
         - [x] Pre-async flush between stream events via `onStreamItemDone: activeSink.flush`.
         - [ ] Validate and audit `csvEncodeBatchAsync` to ensure chunk flushes propagate before batch boundary awaits.
       - **JSONL (`jsonlEncodeAsync`, `jsonlEncodeBatchAsync`)**:
         - [ ] Introduce synchronous fast path in `jsonlEncodeAsync` to avoid `(item) async` closure allocation per item when items and `jsonEncodeAsync` are synchronous.
         - [ ] Validate pre-async flush before awaiting `Future` items in `jsonlEncodeAsync`.
         - [ ] Validate pre-async flush before awaiting async `jsonEncodeAsync` execution.
         - [ ] Audit `jsonlEncodeBatchAsync` to guarantee batch flushes propagate before awaiting downstream sink operations.
    2. *Benchmark & Quantify*: Build benchmark suites comparing allocation counts, microtask queue depth, and throughput for purely synchronous collections, fully asynchronous streams, and mixed async payloads across all encoders.
    3. *Buffer Pooling & Sizing*: Investigate buffer reuse or adaptive sizing in `BufferedStringSink` to reduce heap allocations during multi-megabyte stream serialization.
    4. *Direct Byte Sink Integration*: Explore direct encoding into `ChunkedConversionSink<List<int>>` or `Utf8StreamStringSink` to avoid intermediate UTF-16 string allocations.

- [ ] **2. Convert Stale PRs (>3 Months) Using `pr-to-tolook` Skill**
  - **Idea**: Review and convert open pull requests older than 3 months into structured ToLooks in `tolooks.md` using the `pr-to-tolook` skill, then cleanly close the stale PRs after confirmation.
  - **Context**: As of 2026-11-14, 2 open PRs in `monolib` have been hanging for more than 3 months (created before 2026-08-14), adding noise to health audits and accumulating merge drift.
  - **Investigation**:
    - [ ] [#89](https://github.com/TarasMazepa/monolib/pull/89) [2026-07-23] *Feature/rich text* — inspect diff/comments, distill into a ToLook entry in `tolooks.md`, and close PR once captured.
    - [ ] [#73](https://github.com/TarasMazepa/monolib/pull/73) [2026-04-20] *feat: Add Custom Rich Text Prototype* — inspect diff/comments, distill into a ToLook entry in `tolooks.md`, and close PR once captured.

- [ ] **3. Custom Rich Text Editor with Inline Widgets**
  - **Idea**: Build a Flutter rich text editor in `monolib-flutter` whose text can carry inline widgets (buttons, images, mentions) that move with the text and survive editing, IME input, and export to formats like Markdown.
  - **Context**: Originated from PR [#73](https://github.com/TarasMazepa/monolib/pull/73) (branch `feature/rich-text-prototype-12353613085402940549`), an auto-generated first-step prototype that was left open and stale after the work moved on. Related PR [#89](https://github.com/TarasMazepa/monolib/pull/89) (branch `feature/rich-text`) continues the same goal with a different rendering approach (live widgets overlaid in a `Stack` at boxes reported by a custom `RenderBox`, plus an example app) and should be read alongside it.
  - **Investigation**:
    - *Approach Tried*: Widgets were encoded in-band in a single raw string as a "Zalgo" grapheme cluster (base `a` + a combining mark from U+0300–U+036F whose offset is the widget ID), swapped for `￼` before laying out with a plain `TextPainter` in a `LeafRenderObjectWidget`, with a hand-written `TextInputClient` and caret.
    - *Know-How*:
      - In-band encoding with real Unicode collides with real text: `a` + U+0300 is just "à", so user input can turn into widgets (and the reverse), and the ID space is capped at 112.
      - Three coordinate spaces exist — data string, render string, and the IME's editing value — and each widget is 2 code units in data but 1 in render, so offsets drift after the first widget. The prototype stubbed this mapping as 1:1, which is the hard part left unsolved.
      - The raw data string was sent to the platform IME, and `updateEditingValue` replaced the whole document with whatever came back; a backspace can delete only the combining mark and silently turn a widget back into `a`.
      - `￼` in a plain `TextSpan` reserves only glyph width; real widget sizing needs `PlaceholderSpan`/`WidgetSpan` dimensions, and a leaf render object cannot host child widgets — which is why #89 moved to a `Stack` overlay (at the cost of a one-frame lag via a post-frame `setState`).
    - *Direction*: Keep widgets out-of-band: a structured document model (text runs + widget nodes, or text plus a side table keyed by single Private Use Area code units for a 1:1 offset mapping), render via `WidgetSpan`/`PlaceholderSpan` so Flutter sizes and positions children, and expose only plain text (one placeholder char per widget) to the IME. Before building a custom `RenderBox`, check whether `EditableText` with a custom `TextEditingController.buildTextSpan` is enough.
    - [ ] Is a custom render engine actually needed, or does `EditableText` + `WidgetSpan` cover cursor, selection, and IME needs?
    - [ ] What is the document model (string + side table vs. node tree), and how is it serialized/round-tripped to Markdown?
    - [ ] How should deleting/selecting across a widget behave (atomic unit, undo/redo)?
    - [ ] Reconcile with #89: decide which prototype, if either, is the base for the next attempt.

- [ ] **4. Dart Scripting Tier (`dax-sh`-Style Shell Helper + Single-File Runner)**
  - **Tags**: scripting, dart, cli
  - **Idea**: Make Dart usable for the single-file scripting tier now covered by Bun + `dax-sh`: a small process/shell helper in `monolib-dart` plus a launcher that resolves `package:` imports for a script with no `pubspec.yaml` next to it.
  - **Context**: Motivation: scripts written in Dart from the start need no TypeScript-to-Dart rewrite when they harden, can be merged into bigger tools, and can be compiled, which consolidates scattered Dart code. Measured 2026-12-27 on Dart 3.14.2 / Bun 1.4.5 (macOS arm64). `#!/usr/bin/env dart` runs a `.dart` file directly with no custom shebang, from any directory. A script using only `dart:` libraries needs nothing else. A `package:` import fails unless a `.dart_tool/package_config.json` exists in the script's directory or any ancestor, or is passed with `#!/usr/bin/env -S dart --packages=<absolute path>`. Startup is about 0.26 s for a hello-world against about 0.05 s for Bun + `dax-sh`. Dart has no tagged templates, so the injection-safe form is an argv list (`$(['git', 'commit', '-m', message])`, with collection `if` and spread); `$` is a valid identifier. Starting material: `ExternalCommand` and `ExtendedProcessResult` in `~/stax/cli/lib/external_command/`, which are tied to stax's `Context`.
  - **Investigation**:
    - [ ] Compare against existing pub packages (`cli_script`, `dcli`, `process_run`) before writing a helper.
    - [ ] Design the helper API: argv list in, `.text()` / `.lines()` / `.json()` / `.noThrow()` / `.cwd()` / `.env()` out, inherited TTY by default, piping between commands.
    - [ ] Choose dependency resolution: ancestor `package_config.json`, or a launcher that reads inline dependency comments, caches a resolved config keyed by their hash, and runs `dart --packages=`.
    - [ ] Measure startup with real imports, and whether a cached kernel snapshot or AOT build closes the gap to Bun.
