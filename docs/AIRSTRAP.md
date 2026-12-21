# AirStrap Fitbit Air development

## Phase 1 — read-only preview

If onboarding asks to pair a native wearable, choose Skip for now (do not reset or unpair the Air). From Profile → Settings → App → Connected apps → Wearables → Fitbit Air (experimental), on Android:
- Detect the Air already paired to Google Health, read available device info.
- Read battery level on demand using the published fitbit_air 0.4.0 transport.
- Read one live HR sample via the standard BLE Heart Rate Service (enable Share heart rate in Google Health first).
- Explicitly authorize Health Connect **read** permissions and preview up to seven local calendar days of app-attributed records. Expand a record type to view the latest 20 actual records. Workouts, HR, resting HR, RMSSD HRV, respiratory rate, steps, distance, energy, sleep intervals and stages are requested. No records from other apps are mixed in. Each type reports empty, denied or failed independently.
- Google Health app origin is not proof of a specific physical Air: another Fitbit or Pixel Watch can contribute data. Preview is not used for recovery/strain or saved to the native sensor database.

Setup: leave Google Health installed and connected to your Air. Open Google Health → Connections → Partner apps → Manage Health Connect and grant the Google Health app permission to write the metrics you want to share. Sync the Air. AirStrap's permission prompt requests read access. No Google OAuth, root, login keys, private app data, resets, firmware writes or history ACKs are used. No network calls are added by the preview. Device-screen operations are deliberate, foreground and serialized.

## Verification before a test APK

- Resolve dependencies with Flutter 3.41.6, ensure the new plugin lock entry is committed.
- Run flutter analyze, flutter test --concurrency=1, and the new test/air_health_reader_test.dart.
- Create an independent app identity and icon; verify app update/telemetry/links point to the fork or are disabled. No original package identity or branding should be shipped.
- Build an Android ARM64 debug APK with a unique package name; validate on Galaxy S25 Ultra with Google Health installed and Fitbit Air paired.
- Check current firmware, battery vs Google Health, HR sharing vs app, permissions denied/partial, empty dataset, and repeated read. Ensure Google Health resumes syncing. Keep raw traces and device identifiers private.
- Only claim full support after real device validation; no clinical claims. Data types must not be guessed from missing records.

## Phase 2/3 research

- Official Health Connect: https://support.google.com/googlehealth/answer/14506680
- Flutter native plugin (MIT): https://pub.dev/packages/fitbit_air
- Upstream adapter contract: docs/ADAPTERS.md
- Fitbit open-source Golden Gate transport: https://github.com/Google-Health-API/golden-gate
- Direct HR is a standard share-profile path, not full historical synchronization. The current native plugin uses already-paired Google Health; full offline onboarding and historical offload remain open research. Do not brute force or extract credentials. Never send sync acknowledgments until data has actually been decoded and transactionally committed.

## Android preview builds

This Android-only branch is an independent AGPL-3.0 fork of [OpenStrap Edge](https://github.com/OpenStrap/edge), not endorsed by OpenStrap, Fitbit or Google. Source, licensing and upstream history are retained. The Android application ID is `io.github.roga666.airstrap`; it installs separately from OpenStrap. The original internal Dart package and native namespace remain for compatibility, not as product branding. The launcher and splash use an original AirStrap mark. Upstream community/sponsor links refer to the upstream project, and the project link points to AirStrap.

The GitHub Actions preview deliberately uses an ephemeral debug signature, no release secrets, no companion/backend URL, and no Firebase configuration. Firebase reporting is a no-op in this fork branch; OTA and health database contribution remain disabled. Other optional integrations are inherited and should be used only after the user separately chooses to configure them. No release or Droid-ify publication yet. An eventual stable release must have a permanent AirStrap signing key and fully audit remaining branding for every supported platform. The preview has not yet been hardware-validated.

The preview workflow analyzes, runs the focused data-reader tests, builds an ARM64 APK, verifies package ID and version, and uploads the APK with the resolved dependency lockfile as CI artifacts. A new debug signature may require uninstalling an earlier preview (which deletes its app-local data); do not store important data in it.
