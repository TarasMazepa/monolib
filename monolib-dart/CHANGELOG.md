## 0.1.5

- Adds optional `start` and `end` range parameters to `OnList.toMappedList` and `OnList.toIndexedMappedList`, validated via `RangeError.checkValidRange` without allocating an intermediate sublist.

## 0.1.4

- Adds `CausalException` (and `CausalException.throwNew`) for wrapping an error with a `message` and optional `cause`, `causeStackTrace`, and `suppressed` errors list.

## 0.1.3

- Introduces `JsonMappedConverter` to extract target fields or objects from decoded JSON using `FluentJson` and support stream pipeline fusing.
- Enhances `iterateStreamOrIterable` to return a nullable `Future<void>?`, allowing synchronous collections to complete without allocating a `Future` or yielding to the event loop.
- Optimizes `csvEncodeAsync` to write synchronous rows without awaiting or allocating Futures, while batching writes with `BufferedStringSink` and flushing before awaiting asynchronous rows, cells, or stream events.
- Optimizes `jsonlEncodeAsync` by batching writes with `BufferedStringSink` and flushing before awaiting asynchronous items or stream events.
- Introduces `BufferedStringSink` to buffer writes in memory and flush in chunks or before asynchronous pauses.
- Enhances `iterateStreamOrIterable` to accept `FutureOr<void>` handlers and an optional `onStreamItemDone` callback.

## 0.1.2

- Converts `num` values to `double` automatically when unboxing `double` or `double?` in `FluentJson`.

## 0.1.1

- Exports `JsonStringEscapingSink` to the public API.

## 0.1.0

- Comprehensive documentation harmonization across all modules, standardizing on concise Dartdoc summaries and compilable `Example:` blocks.
- Cleans up and refines public API surface:
  - Unexports package-internal classes (`PillarEntry`, `ScopeEnforcingPillarAccessor`, `ScopeTrackingPillarAccessor`, `OnEmptyIterable`, `OnEmptyIterator`, `JsonStringEscapingSink`) from top-level barrel files.
  - Privatizes internal state, configuration fields, and assertion helpers in `Batcher`, `SingleValueCachingStream`, `CsvMappedDecoder`, `CsvMappedBatchDecoder`, `JsonlCodec`, and `Jsonl*Decoder` classes.
  - Relocates framework-internal dependency resolution logic (`chooseLowestScope`, `PillarFactoryWithScopeTracking`) out of public `PillarScope` and `Pillar` APIs into internal package helpers.
  - Changes `AsyncJsonWritable` from `interface class` to `abstract class`.
  - Removes unused `PillarChangeNotifierInternal`.

## 0.0.63

- Updates `callWithRetryOnFailure` and `retryOnFailure` to throw `ArgumentError` when `times <= 0`.

## 0.0.62

- Adds `FileEnsureOpenExtension` with `openWriteEnsureParent` to easily open a file for writing while ensuring its parent directories exist.

## 0.0.61

- Adds `FutureEventSinkExtension` allowing a `Future<EventSink<T>>` to be used synchronously as an `EventSink<T>` by buffering events until it resolves.

## 0.0.60

- Adds `CompositeEventSink` to forward events to multiple target sinks.

## 0.0.59

- Adds `mappedLastOrNull` to `Stream` extensions (now `OnStream`) to map stream values and return the last non-null mapped result.

## 0.0.58

- Optimizes `getSink()` caching in `csvEncodeAsync`, `jsonlEncodeAsync`, and `jsonEncodeAsync` by using `late final` for zero-byte stream protection without repetitive closure evaluation overhead.
- Refactors `jsonEncodeAsync` to use the `withLazyStringSink` utility, unifying sink lifecycle management with CSV and JSONL encoders.

## 0.0.57

- Adds `JsonStringEscapingSink` for streaming JSON string payloads.

## 0.0.56

- Adds `DenseTable<T>`, `Float64Table`, and `Int32Table` for high-performance, dense 2D data structures backed by single flat lists.

## 0.0.55

- Adds `onError` callbacks to `tryAdd` and `tryAddError` stream extensions to allow reporting of swallowed exceptions.

## 0.0.54

- Adds `onDone` callback to `CsvMappedDecoder` and `JsonlMappedDecoder`.

## 0.0.53

- Adds `onDone` callback to `CsvMappedBatchDecoder` and `JsonlMappedBatchDecoder`.

## 0.0.52

- Refactors `tryAdd` and `tryAddError` extensions to apply to `Sink` and `EventSink` instead of just `StreamController`, enabling broader usage across all sink types while maintaining `StreamController`-specific fast paths.

## 0.0.51

- Adds `tryAddError` to `StreamController` extensions.
- Adds an optional `ignoreError` boolean to `tryAdd` and `tryAddError` which will catch and suppress exceptions when adding to a stream.

## 0.0.50

- Updates `joinWith` method in `OnList` extension to accept an `ifEmpty` callback parameter.

## 0.0.49

- Adds `joinWith` method to `OnList` extension.

## 0.0.48

- Fixes concurrent write crashes in `Batcher` by guaranteeing that internal `onBatch` executions run sequentially, preventing overlapping `IOSink` flush/write errors.

## 0.0.47

- Refactors async encoders to DRY up string sink lazy initialization and batch encoding by introducing `withLazyStringSink` and `encodeBatchAsync` utilities.

## 0.0.46

- Adds `onBatch` callback to `CsvMappedBatchDecoder` and `JsonlMappedBatchDecoder`.

## 0.0.45

- Adds `csvEncodeBatchAsync` and `jsonlEncodeBatchAsync` to encode streams of batches.

## 0.0.44

- Adds `flattenToList({bool cancelOnError = true, bool sync = false})` extension method to `Stream<List<T>>` to efficiently gather and flatten all emitted lists into a single `Future<List<T>>`.

## 0.0.43

- **BREAKING:** `csvEncodeAsync` now uses named arguments (`{required Object items, StringSink? sink, StringSink Function()? sinkProvider}`) to match `jsonlEncodeAsync`.
- Align `CsvCodec` with `JsonlCodec` by introducing a `const` constructor and migrating `encoder` and `decoder` fields to getters.

## 0.0.42

- Complete API symmetry for JSONL decoders by propagating `jsonCodec` through `JsonlMappedDecoder` and `JsonlMappedBatchDecoder`, allowing custom JSON decoders to be injected.

## 0.0.41

- Added `always_use_package_imports` lint rule and applied it project-wide.
- DRY up in-memory `CsvDecoder` and `JsonlDecoder` by delegating structural parsing to their respective chunked decoders.
- Extract `BatchingSinkMixin` to remove batching boilerplate from mapped batch decoders.
- Extract `iterateStreamOrIterable` to consolidate stream/iterable iteration in async encoders.

## 0.0.40

- Performs DRY cleanup on JSONL decoders by moving line sanitization (stripping carriage returns and empty line checks) directly into `JsonlBaseChunkSink`.

## 0.0.39

- **BREAKING:** Removed `csvEncodeAsyncForIOSink`, `jsonlEncodeAsyncForIOSink`, and `jsonEncodeAsyncForIOSink` utilities.
- Extracts duplicated CSV cell escaping logic into `csv_cell_writer.dart` to DRY up encoders.

## 0.0.38

- Performs massive DRY refactoring on chunked decoders by extracting duplicated structural parsing logic into `CsvBaseChunkSink` and `JsonlBaseChunkSink`.

## 0.0.37

- Extracts duplicate `convert` implementation from chunked decoders into a common `ChunkedOnlyConverter` base class.
- Resolves internal private sink naming collisions for mapped CSV decoders.

## 0.0.36

- Renames `CsvRowDecoder` to `CsvChunkedDecoder` and `JsonlMapper` to `JsonlChunkedDecoder` to complete the decoder API matrix unification.
- Rewrites `JsonlChunkedDecoder` to handle its own chunk boundary line splitting, maximizing performance.

## 0.0.35

- Adds `CsvMappedBatchDecoder` and `JsonlMappedBatchDecoder` for high-throughput batch-emitting stream optimizations.
- Renames `MappedCsvRowDecoder` to `CsvMappedDecoder` and `JsonlSplitMapper` to `JsonlMappedDecoder` to unify naming conventions.

## 0.0.34

- Adds `JsonlSplitMapper` converter that fuses line-splitting directly into JSON mapping, eliminating intermediate stream event overhead.

## 0.0.33

- Refactors `MappedCsvRowDecoder` and `CsvRowDecoder` to use synchronous `StreamController` instead of `Stream.multi` to preserve standard stream contracts and lifecycle hooks.

## 0.0.32

- Guarantees `jsonlEncodeAsync` outputs a trailing newline even if item serialization throws an error.
- **BREAKING:** Removes `OnFunctionWithOneArgument` (`withAnArgument`).
- **BREAKING:** Removes `asArgumentIn` and `quotingString` from `OnObject`.

## 0.0.31

- Adds `mapLists` and `whereElements` to `OnStreamOfLists` extension on `Stream<List<T>>`.
- Adds `OnIterableOfNullableBoolFunctions` extension with `combinedEvery` and `combinedAny`.
- Moves `OnNullableString` extension with `emptyToNull` into `on_nullable_string.dart`.
- Enhances `Batcher` documentation and streamlines internal batch tracking.
- **BREAKING:** Removes `mapCatching` from `OnIterable`.
- **BREAKING:** Removes `compareChainReverse` from `OnBool`.
- **BREAKING:** Removes `discardedByFloor` from `OnDouble`.
- **BREAKING:** Removes `OnIterableOfListOfString` (`skipFirstIfIsCsvHeaderRow`).
- **BREAKING:** Removes `OnListOfString` (`isTrimmedDeepEqualsTo`).
- **BREAKING:** Removes `OnString` (`removeEndingNewLine`, `ensureEndsWithADot`, `removeEnclosingQuotationMarks`).
- **BREAKING:** Removes `NullIOSink`.
- **BREAKING:** Removes `OnFunctionReturningList` (`asSkippingMappedToEmptyExpander`).

## 0.0.30

- Adds `JsonlBatchWriter` component to efficiently write high-frequency data to a JSONL file in batches.

## 0.0.29

- Adds `AsyncJsonWritable` interface for providing inversion-of-control when encoding objects asynchronously in `jsonEncodeAsync`.
- Adds `StreamingJsonString` which allows streaming strings directly into the output sink without holding them in memory.

## 0.0.28

- **BREAKING:** Removes `jsonEncodeAsyncForIOSinkProvider` and `jsonlEncodeAsyncForIOSinkProvider`.
- Refactors `jsonlEncodeAsync` to use a `late` variable for sink initialization.
- Cleans up and sorts exports in `fluent_json.dart`, `monolib_dart.dart`, and `stream.dart`.

## 0.0.27

- **BREAKING:** Updates signatures for async JSON/JSONL encoders (`jsonEncodeAsync`, `jsonlEncodeAsync`) to use named arguments (`items`, `sink`, `sinkProvider`).
- Introduces lazy initialization via `sinkProvider` for async encoders. Sinks are now memoized and only spun up upon the first write operation, saving resources for empty streams/iterables.
- Adds automatic resource cleanup (`close()`) for sinks spawned by `sinkProvider`, while respecting caller ownership for directly provided sinks.
- Adds `jsonEncodeAsyncForIOSinkProvider` and `jsonlEncodeAsyncForIOSinkProvider` to support lazy `IOSink` resolution.

## 0.0.26

- Adds `JsonlMapper` and `JsonlMapperSinkInternal` for mapping JSON from chunked JSONL strings.
- Fuses utf8 decoding with line splitting in `utf8DecodeAndLineSplit` extension on `Stream<List<int>>`.

## 0.0.25

- Adds `MappedCsvRowDecoder` for streaming asynchronous chunked CSV parsing with mapping and filtering support.

## 0.0.24

- Adds `LazyJson` class to defer JSON evaluation.

## 0.0.23

- Adds `StreamWhereTypeExtension` with `whereType<R>()` method to `Stream`.
- Adds `MapNotNullStreamExtension` with `mapNotNull<R>()` method to `Stream`.

## 0.0.22

- Adds `CsvRowDecoder` for streaming asynchronous chunked CSV parsing.
- Adds rfc4180 compatibility parity tests for Csv encoders/decoders.

## 0.0.21

- Adds `Iso8601WithTimeZone` extension on `DateTime` with `toIso8601StringWithTz` method.

## 0.0.20

- Adds `Flag` and related models (`FlagFindResult`, `FlagFindType`, `OptionalFlagResult`) for parsing CLI arguments to `cli.dart`.

## 0.0.19

- Adds Zalgo encoding and decoding functions

## 0.0.18

- CsvDecoder - ensuring that no empty lists would be output at the end of the csv list of lists

## 0.0.17

- Enhances `Batcher` with proper asynchronous disposal (waits for all in-flight batches) and allows nullable limits (`maxBatchSize` / `maxDuration`). Adds `throwOnAddAfterDispose` configuration flag.
- Adds `OnStreamOfListOfInt` extension on `Stream<List<int>>` with `readLine()` and `utf8DecodeAndLineSplit()`.

## 0.0.16

- Adds `jsonEncodeAsyncForIOSink`, `jsonlEncodeAsyncForIOSink`, and `csvEncodeAsyncForIOSink`

## 0.0.15

- Adds `csvEncodeAsync` asynchronous CSV stream encoder
- Adds `OnFutureFunction` extension with `asyncCallWithRetryOnFailure` and `asyncRetryOnFailure` global function

## 0.0.14

- Adds `withIOSink` to `IOSink`

## 0.0.13

- Adds `withIOSink` to `IOSink Function()`

## 0.0.12

- Actually adds jsonlEncodeAsync

## 0.0.11

- Adds jsonlEncodeAsync

## 0.0.10

- Adds `toExtendedRadixString` extension method to `int`
- Removes `min()` and `max()` extension methods

## 0.0.9

- Adds `OnString.parseAsFluentJson` extension
- Adds CSV codec and extensions
- Adds `OnDouble`, `OnFunctionWithNoArguments`, `OnFunctionWithOneArgument`, `OnIterableOfNum`, `OnListOfLists`, and `OnString` extensions.
- Adds `TableCellAlignLeft` and `TableCellAlignRight` for table formatting.



## 0.0.8

- Fixes ConcurrentModificationError in PillarChangeNotifier during notification.
- Extracts PillarChangeNotifierInternal into a separate file.

## 0.0.7

- Adds `JsonlCodec`
- Adds `OnIterableOfStreamControllers`
- Adds `OnFunctionReturningList`
- Adds `OnListOfStreamControllers`
- Adds `OnStreamController`
- Adds `OnStreamOfLists`
- Adds `SingleValueCachingStream`
- Adds `StreamWithClose`

## 0.0.6

- Adds `NullIOSink`

## 0.0.5

- Changes `jsonEncodeAsync` signature to use `Object?` instead of `dynamic`

## 0.0.4

- Adds `jsonEncodeAsync` streaming JSON encoder

## 0.0.3

- Adds various extension methods
- Adds FluentJson

## 0.0.2

## 0.0.1

## 0.0.0

- Initial version.
