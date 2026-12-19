# Field Visit Logger

An offline-first Flutter app for Android. Log a shop visit, see today's visits and track sync status. SQLite saves each visit before upload and doubles as a persistent retry queue.

## Run

Use Flutter stable (tested with 3.50.3), JDK 17, the Android SDK and an Android device or emulator. From the repository root, run:

```sh
flutter run
```

The first build needs internet. No server or API key is required.

**Try it:** Enable **Simulate offline** in the menu, save a visit and reopen the app. The visit and offline setting persist. Turn simulation off while connected to retry immediately.

## No Flutter setup?

Download field-visit-logger.apk from the [latest release](https://github.com/Abhinavp16/field-visit-logger/releases/latest) and install it on an Android phone (allow installs from unknown sources). No GitHub sign-in needed.

## Verify

Run `flutter analyze` and `flutter test`. On Android, run `flutter test integration_test/restart_test.dart` to check SQLite recovery. [CI builds and debug APKs](https://github.com/Abhinavp16/field-visit-logger/actions/workflows/flutter.yml).

## What I'd do next

The fake API deduplicates UUIDs in memory and retries run while the app is open. I'd add durable server-side deduplication, background sync and a physical-device force-stop test.

## What I verified

TODO: Add my verification notes.

## Demo video

[TODO: Add demo video link](#demo-video)
