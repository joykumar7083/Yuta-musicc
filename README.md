# YUTA Music

A Spotify-style personal music player built with Flutter for Android.

## Features

- JioSaavn-powered song search and streaming through the configured YUTA Music API.
- Song, album, artist and playlist search endpoints.
- Song details by ID, multiple songs by IDs/link, and song suggestions.
- Home, genre search, library, liked songs, playlists and recently played.
- Queue, shuffle, repeat, gapless playback and playback speed.
- Background playback with lock-screen and notification controls.
- Sleep timer and locally saved library.
- iOS-inspired glass UI.

## API

Base URL: `https://yuta-music-api.vercel.app`

The app uses these routes:
- `/api/search/songs?query=`
- `/api/search/albums?query=`
- `/api/search/artists?query=`
- `/api/search/playlists?query=`
- `/api/songs/{id}`
- `/api/songs?ids=` or `/api/songs?link=`
- `/api/songs/{id}/suggestions`
- `/api/albums?id=` or `/api/albums?link=`
- `/api/artists?id=` or `/api/artists?link=`
- `/api/playlists?id=` or `/api/playlists?link=`

## Build APK with GitHub Actions

Every push to `main`, pull request to `main`, or manual workflow dispatch runs the Android build.

1. Open the repository's **Actions** tab.
2. Select **YUTA Music Android Build**.
3. Open the latest run after it completes.
4. Download the **YUTA-Music-Android** artifact ZIP and extract the APK.

No API key or GitHub secret is required for the configured API base URL.

## Local build

Install Flutter stable and Java 17, then run:

```bash
flutter create --platforms=android --org com.yuta.music .
bash scripts/setup_android.sh
flutter pub get
flutter analyze
flutter build apk --release
```

## Note

This app accesses a third-party, unofficial JioSaavn-compatible API. Music availability and stream URLs depend on that service and the rights/availability of the upstream catalogue.
