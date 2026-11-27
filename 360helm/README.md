# 360HELM

A 360° video platform for iOS and Android. One admin publishes live 360°
streams (Insta360 → YouTube Live 360), recorded 360° videos, and replays;
everyone else watches, either by moving their phone or in VR Cardboard mode.

![Phase 1 screens](screenshots/phase1_overview.png)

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

## Rebranding

All colours live in `lib/core/theme/app_colors.dart`. The logo is
`lib/core/widgets/helm_logo.dart`; set `brandLogoAsset` there to use an image file.
