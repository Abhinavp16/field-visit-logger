# Field Visit Logger

## What it does

Log a shop visit with an outcome and optional note, even without a signal.
See today's visits, their sync status and how many older visits still need to sync.

## Screens

<table>
<tr><th>Visits</th><th>Log a visit</th><th>Offline</th><th>Empty</th></tr>
<tr>
<td><img src="docs/screenshots/list.png" width="220" alt="Today's visits"></td>
<td><img src="docs/screenshots/form.png" width="220" alt="Filled visit form"></td>
<td><img src="docs/screenshots/offline.png" width="220" alt="Waiting for network"></td>
<td><img src="docs/screenshots/empty.png" width="220" alt="No visits yet today"></td>
</tr>
</table>

## Platform

Android only. iOS is not set up.

## Requirements

Flutter stable, JDK 17, the Android SDK and an Android emulator or phone.

## Run

Run `flutter run` from a clean clone to use the default font.

Optional: After reading the [ITF Free Font License](https://www.fontshare.com/licenses/itf-ffl), run `dart run tool/fetch_fonts.dart` first to install [Cabinet Grotesk](https://www.fontshare.com/fonts/cabinet-grotesk) locally.

Icons by [Hugeicons](https://pub.dev/packages/hugeicons) (MIT).

## No Flutter setup?

Download field-visit-logger.apk from the [latest release](https://github.com/Abhinavp16/field-visit-logger/releases/latest) and install it on an Android phone (allow installs from unknown sources). No GitHub sign-in needed.

## Test

Run `flutter test` for unit and widget tests. CI runs the SQLite restart and demo tests on an Android emulator.

Refresh the screenshots and demo video with the [Update README media](https://github.com/Abhinavp16/field-visit-logger/actions/workflows/media.yml) workflow.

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

I tested the APK on the Android emulator on my laptop and on my own Android phone.

- Saved a visit with internet on. It showed Syncing and then Synced within a second.
- Turned on airplane mode (also tried the Simulate offline option) and saved another visit. It stayed on the phone with "Waiting for network".
- Closed the app fully from recents and opened it again. Both visits were still there, and the offline setting was remembered too.
- Turned internet back on and the pending visit synced on its own.
- Tried saving an empty form. Both error messages showed, and they went away as soon as I filled the fields.

`flutter analyze` has no issues and `flutter test` passes. The emulator test in GitHub Actions also reopens the app's storage and runs the full offline flow. The screenshots and video above come from that run.

Not handled yet: the fake API forgets synced IDs when the app restarts, and syncing only happens while the app is open.

## Demo video

[Watch the demo](docs/demo.mp4)

Recorded on an Android emulator in CI: offline save, restart, back online, synced.
