# YUTA Music

A Spotify-style personal music streaming app built with Flutter (Android).

## Features

- Splash screen, Home shelves, Search with genre browse, Library
- Mini player and full player with queue, shuffle, repeat, gapless play
- Background play with lock screen and notification controls
- Sleep timer (15, 30, 45, 60 min, or end of track)
- Playback speed
- Liked songs, playlists, recently played (saved on device)
- Frosted glass bars, haptics, bouncy scroll, swipe-back (iOS-style feel)
- Popup dialogs instead of toasts
- Swappable music source layer (Jamendo by default, Creative Commons licensed)

## Setup

1. Get a free client ID at https://devportal.jamendo.com
2. Add it as a GitHub repo secret named `JAMENDO_CLIENT_ID`
3. Push to `main`. GitHub Actions builds the APK (Actions tab, then Artifacts)

The workflow must run `bash scripts/setup_android.sh` right after `flutter create`.

Local run: `flutter run --dart-define=JAMENDO_CLIENT_ID=your_id`
