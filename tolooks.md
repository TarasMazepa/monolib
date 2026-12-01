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

- [ ] **4. Rich Text Editor Rendering via Custom `RenderBox` + Live Widget Overlay**
  - **Idea**: Find a rendering and editing architecture for the `monolib-flutter` rich text editor in which inline widgets are real, interactive Flutter widgets that are laid out with the text, stay in sync with the document through every edit, and are pluggable rather than hard-coded.
  - **Context**: Originated from PR [#89](https://github.com/TarasMazepa/monolib/pull/89) (branch `feature/rich-text`), a hands-on prototype with a full example app that went stale after its last commit ("implement interactive widget embedding foundation") without review. It is the second attempt at the same goal as PR [#73](https://github.com/TarasMazepa/monolib/pull/73), which was already converted into ToLook 3 via PR [#359](https://github.com/TarasMazepa/monolib/pull/359); read both together.
  - **Investigation**:
    - *Prior Art*: A `LeafRenderObjectWidget` whose `RenderBox` implements `TextInputClient` directly, holds one `TextPainter`, and draws its own caret. Widgets are stored as a single `￼` in the text plus a side list (`_metadataRegistry`) ordered by position; the text is split on `￼` into `TextSpan`s with sized placeholder `WidgetSpan`s, `setPlaceholderDimensions` reserves space, and `inlinePlaceholderBoxes` are reported to the parent, which overlays the live widgets (`ElevatedButton`, `Image.network`) in a `Stack` via `Positioned`. Compared with #73, one code unit per widget gives a 1:1 offset mapping between the document, the painter, and the IME, which resolves #73's biggest problem.
    - *Friction*:
      - Keeping the side list in sync is guesswork. `updateEditingValue` counts `￼` before and after and removes entries after the longest common prefix. That fails if a user pastes or types `￼` (count grows, but there is no registry entry), if a single IME replacement both removes and adds widgets, or if a widget is deleted after an earlier edit in the same update. The `i < length` guards hide the drift instead of exposing it.
      - A leaf render object cannot own child widgets, so live widgets sit in a sibling overlay fed by a layout callback and a post-frame `setState`. That causes a one-frame lag, layout state flows back up into widget state (and is compared by list identity, so every layout triggers a rebuild), and paint order and hit testing are split between two trees.
      - Placeholder sizes are fixed per type in two places (span building and `performLayout`), so the real widget is squeezed into a guessed box instead of being measured. An image of unknown aspect ratio or a localized button label does not fit.
      - Widget kinds and their builders are a hard-coded `if/else` over data classes inside the editor, and the data mixes content with UI behavior (a button that carries snackbar text). That blocks third-party widget types and clean serialization.
      - Writing a `TextInputClient` by hand means reimplementing everything `EditableText` provides: selection painting, hardware-key navigation, composing-region display, undo/redo, toolbar, autofill, and accessibility. The prototype stubs most of these as no-ops.
      - Most of the ~5.4k added lines are generated platform scaffolding for the example app (Android/iOS/macOS/Linux/Windows/web). The editor itself is about 430 lines.
    - *Candidate Options*:
      1. **`EditableText` + custom `TextEditingController.buildTextSpan`** (preferred first check): keep `￼` placeholders in the plain text and return real `WidgetSpan`s, so Flutter measures, lays out, paints, and hit-tests children natively with no overlay. Track widget identity in the controller and reconcile on each `value` change.
      2. **Multi-child custom `RenderBox`** (`MultiChildRenderObjectWidget` with `ContainerRenderObjectMixin`, the way `RenderParagraph` hosts `WidgetSpan`s): lay out the children first, then feed their real sizes into `setPlaceholderDimensions`. This removes the overlay and the frame lag if a custom engine is still justified.
      3. **Structured document model** (text runs plus widget nodes with stable IDs) as the source of truth, projected to the plain-text-plus-placeholders form for the IME and the painter. Edits are applied as diffs against the model, which makes widget deletion, undo, and Markdown round-trips well defined. This combines with option 1 or 2.
      4. **Pluggable widget registry**: map a serializable widget `type` + payload to a builder supplied by the host app, instead of hard-coded `if/else` branches.
    - [ ] Does option 1 cover caret, selection, and IME behavior around `WidgetSpan`s well enough to drop the custom render engine entirely?
    - [ ] How are stray or pasted `￼` characters handled (strip on input, or map to an "unknown widget" node)?
    - [ ] Should the example app be trimmed to one platform (or web only) to keep generated scaffolding out of the diff?
    - [ ] Merge with ToLook 3: decide whether to keep one combined rich text ToLook once a direction is chosen.
