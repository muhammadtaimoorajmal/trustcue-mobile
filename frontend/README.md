# TrustCue: Flutter client

This is the Flutter package for the TrustCue Android app. The project overview, screenshots and downloads are in the [repository README](../README.md).

## Quick start

```bash
flutter pub get
flutter run          # runs offline; no account or backend required
flutter test         # unit and widget tests
flutter analyze
```

## Layout

| Path | Contents |
| :--- | :--- |
| `lib/app/` | Routes, bindings, startup and splash |
| `lib/core/` | Theme, networking, errors and shared widgets |
| `lib/features/` | Feature modules, each split into `domain`, `data` and `presentation` |
| `test/` | Unit and widget tests |
| `integration_test/` | Journeys that run on a device |
| `scripts/build_release.ps1` | Signed and verified release build |

For build configuration, signing and device testing, see [docs/DEVELOPMENT.md](../docs/DEVELOPMENT.md).
