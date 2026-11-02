# Contributing to mucke

## Hints for building the app

`haudiotagger` requires JDK 17 to build. If this is not part of the standard path,
it might be required to tell Gradle or Flutter where to find it.

This can be done by running:

``` bash
flutter config --jdk-dir=<PATH TO JDK 17>
```

## F-Droid: the haudiotagger wasm asset

`haudiotagger` declares `pkg/haudiotagger_bg.wasm` and `pkg/haudiotagger.js` as
unconditional Flutter assets. They are only used on web. Flutter has no platform-conditional assets, so every APK carries ~2.1 MB of dead weight.

F-Droid's scanner flags `.wasm` as a binary and, because `src/.pub-cache` is in
`scandelete`, deletes it. The build then fails with:

```
No file or variants found for asset: packages/haudiotagger/pkg/haudiotagger_bg.wasm.
```

The fix lives in the fdroiddata metadata (`metadata/rocks.mucke.yml`), not in this
repo. Add this to `prebuild`, after `pub get`:

``` yaml
      - sed -i '/pkg\/haudiotagger_bg\.wasm/d'
        $PUB_CACHE/hosted/pub.dev/haudiotagger-*/pubspec.yaml
```

`prebuild` runs before the source scan, so the declaration is removed before the
scanner deletes the file. This also drops the wasm from the APK.