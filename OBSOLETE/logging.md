# Logging review

## Overview

The application uses `package:logging` for most application logs and bridges `Logger.root` records into a global `Talker` instance. Talker writes to the console and to:

`{application documents directory}/logs/mucke.log`

The file sink rotates to `.1`, `.2`, and `.3` after 5,000 writes. Logging is initialized from `main.dart` with `Level.ALL`.

## Findings

### High priority

#### 1. Synchronous file I/O runs on the UI isolate

`src/lib/system/logging.dart` uses `writeAsStringSync()` for every Talker event. The application also enables `Level.ALL` and emits many `fine`-level messages, including during library scanning, playback, navigation, and queue updates.

This can block the UI isolate and cause frame drops or playback latency.

**Recommendation:** Queue log entries and flush them asynchronously in batches, or use an asynchronous file sink. Avoid enabling verbose logging by default in production.

#### 2. `initLogging()` is not idempotent

Every call to `initLogging()` adds a new `Logger.root.onRecord` listener. The resulting subscription is not stored or canceled.

Repeated initialization can cause:

- duplicated console output;
- duplicated file entries;
- writes to stale log files; and
- retained Talker instances and stream subscriptions.

**Recommendation:** Store the root logger subscription and cancel it before reinitializing, or make initialization explicitly idempotent.

#### 3. File-write failures can affect application behavior

The call to `writeAsStringSync()` is outside the rotation error handler. Failures caused by a full disk, changed permissions, or filesystem problems can propagate from the logging observer into application code.

**Recommendation:** Treat file logging as best-effort. Catch write failures, avoid recursively logging sink failures through the same logger, and optionally disable the sink after repeated failures.

#### 4. Production logging is excessively verbose

`src/lib/main.dart` initializes logging with `Level.ALL`. This enables high-volume debug output and increases the impact of synchronous file I/O.

**Recommendation:** Use `INFO` or `WARNING` in release builds. Enable `FINE`/`ALL` only through a diagnostic or development setting.

### Medium priority

#### 5. Rotation is based on write count rather than file size

Rotation occurs after 5,000 observer writes, not after a defined number of bytes or physical lines. A single error with a large stack trace may add many lines. Existing oversized log files are not checked during startup.

Additionally, the counter is reset before rotation completes, so a failed rotation can leave the active file growing indefinitely.

**Recommendation:** Rotate based on file size, optionally combined with a record threshold. Check the existing file size at startup and only reset rotation state after successful rotation.

#### 6. Error and stack-trace data is inconsistently preserved

For `SEVERE` records, error and stack trace values are passed to Talker. For warning, info, and debug records, they are embedded into the formatted message instead.

This loses structured exception information and can make filtering or analysis less useful.

**Recommendation:** Preserve error and stack-trace values as structured data for all supported severities, rather than embedding them into the message.

#### 7. Direct `print()` and `debugPrint()` calls bypass the logging system

There are numerous direct print calls under `src/lib`. These messages:

- are not included in Talker history;
- are not written to `mucke.log`;
- cannot be filtered by `logging.Level`; and
- may expose file paths or user data in console output.

**Recommendation:** Replace diagnostic prints with named `Logger` instances. Replace exception prints with log calls that include both the error and stack trace.

#### 8. Some exception handlers discard stack traces

Several handlers use `catch (e)`/`catch (ex)` and log only the exception. Others intentionally suppress errors with `catch (_)`, without documenting the reason.

Examples include code in:

- `src/lib/system/datasources/local_music_fetcher_impl.dart`;
- `src/lib/presentation/pages/init/init_page.dart`; and
- related data-source and export code.

**Recommendation:** Use `catch (error, stackTrace)` and log both values at an appropriate severity. Document intentionally ignored exceptions.

### Low/medium priority

#### 9. Access before initialization has weak release-mode diagnostics

The global `talker` getter relies on an `assert` before force-unwrapping `_talker`. Assertions are disabled in release builds, so accessing it too early produces a generic null-check failure.

**Recommendation:** Throw an explicit `StateError`, expose a nullable/initialized API, or provide a no-op Talker before asynchronous file setup completes.

#### 10. Logging behavior is not covered by tests

There are no logging-specific tests for:

- root logger bridging and severity mapping;
- repeated initialization;
- file creation and appending;
- rotation;
- error and stack-trace preservation;
- pre-initialization access; or
- file-sink failures.

**Recommendation:** Extract the bridge and file observer behind testable abstractions, then add tests using a temporary directory and an in-memory observer.

## Recommended implementation order

1. Replace synchronous per-record writes with queued asynchronous writes.
2. Make `initLogging()` idempotent and manage the root logger subscription lifecycle.
3. Ensure file-sink failures never break application operations.
4. Reduce default release verbosity.
5. Replace direct prints and preserve exception stack traces.
6. Change rotation to a size-based policy.
7. Add focused logging tests.
