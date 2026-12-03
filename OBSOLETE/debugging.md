# Debugging

## Android startup and Android Auto

When `mucke` does not start, especially when the problem occurs while connecting to Android Auto, inspect Android's system logs in addition to the application's explicit log file.

The Android Auto integration can connect directly to the `audio_service` media service. As a result, a failure may occur before the Flutter activity or Dart `main()` is started, meaning that no entries are written to `mucke.log`.

### Identify the package ID

The package ID depends on the build variant:

- `rocks.mucke` — release
- `rocks.mucke.dev` — development
- `rocks.mucke.github` — GitHub build

Make sure the device is connected and visible to ADB:

```sh
adb devices
```

### Capture a reproduction

Clear previous logs, force-stop the app, reproduce the problem, and save the system log to a file:

```sh
adb logcat -c
adb shell am force-stop rocks.mucke
adb shell monkey -p rocks.mucke 1
adb logcat -d -v threadtime > mucke-logcat.txt
```

Replace `rocks.mucke` with the package ID of the installed build. For an Android Auto-specific problem, start the capture before connecting Android Auto and stop it after reproducing the failure. Keep the timestamp of the reproduction so the relevant section can be found easily.

To watch relevant messages interactively instead:

```sh
adb logcat -v threadtime | grep -iE \
  'androidauto|car|media|browser|audio|flutter|rocks\\.mucke|fatal|exception|crash|anr'
```

A broader filter for application startup and media-service errors is:

```sh
adb logcat -v threadtime \
  AndroidRuntime:E \
  ActivityManager:E \
  ActivityTaskManager:E \
  MediaSessionService:V \
  MediaBrowserService:V \
  AudioService:V \
  Flutter:V \
  '*:S'
```

Shell quoting may need to be adjusted depending on the shell and ADB version. Capturing the complete log is preferable when in doubt.

### Check process exits, crashes, and ANRs

```sh
adb shell dumpsys activity exit-info rocks.mucke
adb shell dumpsys package rocks.mucke
adb shell dumpsys media_session
adb shell dumpsys audio
```

`exit-info` can indicate whether Android killed the process, whether it crashed, or whether it was affected by an ANR (application not responding).

For suspected hangs or ANRs, also inspect:

```sh
adb shell dumpsys activity processes | grep -A30 -B5 rocks.mucke
adb shell dumpsys dropbox --print | grep -iE 'anr|crash|rocks\\.mucke'
```

### What to look for

Search the output for:

- `FATAL EXCEPTION`, `RuntimeException`, or `SecurityException`
- `Application Not Responding` or `ANR`
- `ForegroundServiceStartNotAllowedException`
- media browser, media session, audio focus, or audio service errors
- plugin registration failures
- process termination or low-memory kills
- errors mentioning `rocks.mucke` or `com.ryanheise.audioservice.AudioService`

The application log at `{appDocumentsDirectory}/logs/mucke.log` contains records emitted through `package:logging`. It does not automatically contain every `print()` call, Android log message, plugin message, or failure that happens before Dart logging is initialised. Therefore, collect both `mucke.log` and the relevant `adb logcat` output when reporting a startup problem.

### Dart-side uncaught errors

Dart-side framework and platform errors can be forwarded to the application logger, provided Flutter has already started. Install these handlers as early as possible after `WidgetsFlutterBinding.ensureInitialized()`:

```dart
FlutterError.onError = (details) {
  Logger('FlutterError').severe(
    details.exceptionAsString(),
    details.exception,
    details.stack,
  );
};

PlatformDispatcher.instance.onError = (error, stack) {
  Logger('PlatformError').severe(
    'Unhandled platform error',
    error,
    stack,
  );
  return true;
};
```

These handlers cannot capture failures that occur before the Flutter engine starts or entirely inside Android/native code; those require `adb logcat`.
