# MeloWave

MeloWave is an independent cross-platform music player project inspired by familiar desktop music-player workflows, with an original modern dark interface.

## Targets
- Windows
- macOS
- Android
- iOS

## MVP 0.1
- Import audio files selected by the user
- Local playback, pause, previous/next
- Shuffle and repeat
- Seek and volume controls
- Responsive dark UI

## Stack
- Flutter / Dart
- just_audio for playback
- file_picker for native file selection

## Run locally
Install Flutter stable and the platform toolchain, then:

```bash
flutter doctor
flutter create . --platforms=windows,macos,android,ios
flutter pub get
flutter run -d windows
```

Use `flutter devices` to list available targets. iOS and macOS builds require macOS; iOS also requires Xcode.

## Build
```bash
flutter build windows
flutter build macos
flutter build apk
flutter build ios
```

## Roadmap
1. Local playback MVP
2. Metadata, album art, LRC lyrics and persistent playlists
3. Background playback and lock-screen controls
4. Equalizer and audio effects where supported
5. Licensed online music provider integration
6. Signed installers and store release preparation

## Music rights
Online catalogs and streams must be supplied by licensed providers. MeloWave does not bundle commercial music, scrape protected streams, or reuse third-party proprietary code/artwork.
