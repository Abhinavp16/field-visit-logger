# Field Visit Logger

## What it does

Log a shop visit with an outcome and optional note, even without a signal.
See today's visits, their sync status and how many older visits still need to sync.

## Platform

Android only. iOS is not set up.

## Requirements

Flutter stable, JDK 17, the Android SDK and an Android emulator or phone.

## Run

From the project root, run these commands. The first build needs internet.

```sh
flutter pub get
flutter run
```

## No Flutter setup?

Open the latest green [Flutter checks](https://github.com/Abhinavp16/field-visit-logger/actions/workflows/flutter.yml) run, download **field-visits-debug** under Artifacts and extract `app-debug.apk`. Sign in to GitHub to download artifacts.

## Test

Run `flutter test` for unit and widget tests. CI runs the SQLite restart and demo tests on an Android emulator.

## Demo steps

1. Enable **Simulate offline** in the menu or use airplane mode with Wi-Fi off.
2. Log a visit. Close the app fully and reopen it the same day.
3. Check that the visit is still there. Go back online and turn off simulation.
4. Watch the badge change to **Synced**.

## Design

The SQLite row is also the outbox entry. One local write saves the visit and queues it without waiting for a network response. A single-run guard queues another pass if a visit arrives during upload.

Failures retry with exponential backoff and jitter, capped at five minutes. Startup resets interrupted uploads from syncing to pending. Each retry reuses the device-generated UUID so the API can recognise duplicates.

## Trade-offs and limits

The fake server only remembers IDs in memory. Sync stops when the app closes. Visits have no photos.

## What I'd do next

Use WorkManager for background sync and a real API with server-side idempotency keys. Add an edit flow that handles conflicts, photo uploads and iOS support.

## What I verified

TODO: Add my verification notes.

## Demo video

[TODO: Add demo video link](#demo-video)
