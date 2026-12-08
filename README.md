# YUTA Music

A Spotify-style personal music player built with Flutter for Android.

## Features

- Song, album, artist and playlist search, with full Artist and Album pages.
- Smart recommendations ("Made for you", "Because you listened to", artists you may like).
- Autoplay similar songs when your queue ends.
- Home, genre search, library, liked songs, playlists and recently played.
- Queue, shuffle, repeat, gapless playback and playback speed.
- Background playback with lock-screen and notification controls (keeps playing after the app is closed).
- Offline downloads and automatic scan of every song on the phone (after storage permission).
- iOS 17 style "No Internet" dialog that opens Offline Music.
- Settings screen: streaming quality, autoplay, notifications, background playback, storage, offline alert.
- Sleep timer and locally saved library.
- Animated iOS-inspired glass UI.

## Build APK with GitHub Actions

Every push to `main`, pull request to `main`, or manual workflow dispatch runs the Android build.

1. Open the repository's **Actions** tab.
2. Select **YUTA Music Android Build**.
3. Open the latest run after it completes.
4. Download the **YUTA-Music-Android** artifact ZIP and extract the APK.

No API key or GitHub secret is required.

## Local build

Install Flutter stable and Java 17, then run:

```bash
flutter create --platforms=android --org com.yuta.music .
bash scripts/setup_android.sh
flutter pub get
flutter analyze
flutter build apk --release --obfuscate --split-debug-info=build/debug-info
```

## Note

This app accesses a third-party, unofficial JioSaavn-compatible API. Music availability and stream URLs depend on that service and the rights/availability of the upstream catalogue.
