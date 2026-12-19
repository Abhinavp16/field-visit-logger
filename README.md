# Field visits

Log visits on Android without a connection. A save confirmation means SQLite committed the visit. The badge shows whether the fake API acknowledged it.

## Run

With Flutter stable (templates from 3.50.0), JDK 17, an Android SDK and one connected Android device or emulator, run `flutter run` from the project root. The first build needs internet for packages and Gradle. No server or credentials are required.

## Restart demo

1. With the phone connected, open the app bar menu and enable **Simulate offline**. Wait for the banner.
2. Tap **Log a visit**, enter a shop, choose an outcome and save. Expect a local confirmation and then **Failed** with a retry time.
3. Force-stop and reopen the app on the same day without clearing data. Expect the same visit and offline banner.
4. Disable **Simulate offline**. Expect the badge to change to **Synced**. Pull to refresh twice and check that the list still contains one visit.

## Design

Each SQLite row doubles as an outbox entry. This keeps the visit and delivery state in one write. Riverpod exposes a stream for the local calendar day. Older visits remain eligible for upload. The app restores the offline setting before syncing and resets interrupted uploads to pending.

A single worker coalesces overlapping triggers. It runs at startup, after saves, on resume, on reconnection and every 15 seconds in the foreground. Failures back off from 5 seconds with up to 20% jitter, capped at 5 minutes. Automatic retry waits for a timer tick. Manual sync and reconnection bypass the delay.

## Verification and limits

- `dart tool/check_sync.dart` passed all eight standalone cases. Scoped Dart analysis found no issues.
- `flutter analyze` and `flutter test` cover the full project and unit/widget suite respectively. Run `flutter test integration_test/restart_test.dart` on Android for a SQLite close/reopen check. It does not kill the app process.
- Unverified here: clean Android launch, full analysis, Flutter tests and the manual demo. The SDK cache was read-only, dependencies could not be fetched and ADB failed to start. No lockfile was generated.
- The stub deduplicates UUIDs only within a process. A production server needs durable idempotency. Next I would verify the device flow and commit the resolved lockfile. No background worker, photos or recording.
