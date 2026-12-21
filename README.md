# AirStrap

Independent, Android-first wearable health app based on [OpenStrap Edge](https://github.com/OpenStrap/edge). AirStrap aims to add Google Fitbit Air support without requiring a paid subscription for its own functionality. This is an unofficial community fork; neither OpenStrap nor Google endorses it.

**Development status:** experimental source only; no AirStrap APK has been released. Do not uninstall Google Health, unpair your Air, or change firmware to try this project.

## Development

- Phase 1: explicit read-only Bluetooth diagnostics and Health Connect record preview.
- Phase 2: validate on real Air hardware; persist source-attributed records, sleep intervals and reliable sync cursors, then integrate history with the app's analytics where sufficient inputs exist.
- Phase 3: research direct, authenticated history synchronization using supported interfaces and public protocol research. No device resets, firmware changes or destructive history ACKs.
- Phase 4: Android-specific rebranding, new package identifier, signed test builds, and optional Droid-ify distribution.

See [Air development notes](https://github.com/Roga-666/AirStrap/blob/fitbit-air-dev/docs/AIRSTRAP.md) for scope, setup and limitations, and [the development branch](https://github.com/Roga-666/AirStrap/tree/fitbit-air-dev) for work in progress.

## Attribution and license

AirStrap is a fork of [OpenStrap Edge](https://github.com/OpenStrap/edge), licensed under AGPL-3.0. The original project's copyright, license, and notice files remain in this repository. Its software trademarks are not licensed for use by modified distributions; no modified binary is distributed here pending independent branding. The [original development guide](docs/DEVELOPMENT.md) describes the shared architecture.

The experimental transport uses the [fitbit_air Flutter package](https://pub.dev/packages/fitbit_air) (MIT), which in turn includes Golden Gate, Mbed TLS and lwIP; their license notices are registered in the application's license screen. Google Fitbit and Fitbit Air are trademarks of Google LLC, used only to describe compatibility.
