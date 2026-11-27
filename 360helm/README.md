# 360HELM

A 360° video platform for iOS and Android. One admin publishes live 360°
streams (Insta360 → YouTube Live 360), recorded 360° videos, and replays;
everyone else watches, either by moving their phone or in VR Cardboard mode.

![Sign-in screens](screenshots/phase1_overview.png)
![Home, player and admin panel](screenshots/phases2to5_overview.png)

## Quick start

```bash
cd 360helm
flutter pub get
flutter run
```

Before Firebase is configured, the app opens a "Firebase is not configured
yet" screen. Follow **[docs/SETUP.md](docs/SETUP.md)**.

## Docs

- [docs/SETUP.md](docs/SETUP.md): Firebase, Google, Apple and phone auth, admin account, acceptance checklist
- [docs/DATA_MODEL.md](docs/DATA_MODEL.md): Firestore collections, video-source abstraction, premium plan
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): folder structure, layers, testing, roadmap
- [docs/STREAMING_AND_SECURITY.md](docs/STREAMING_AND_SECURITY.md) (in Arabic): recommendations for quality, buffering, YouTube vs. own server, security

## Brand

- Colours, taken from the logo: green `#41BA61` ("360") and red `#EE373E` ("HELM"). They are defined in `lib/core/theme/app_colors.dart`.
- Logo artwork lives in `assets/branding/`. `logo_original.png` is the file as supplied; the others are versions for dark backgrounds, plus the icon and splash sources.
- After changing `app_icon*.png` or `splash_logo.png`, regenerate the native icons and launch screens:
  `dart run flutter_launcher_icons && dart run flutter_native_splash:create`
  The icon tool rewrites one Xcode setting incorrectly. Revert that edit with
  `git checkout ios/Runner.xcodeproj/project.pbxproj`.
