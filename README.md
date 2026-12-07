# YUTA Music

A Spotify-style personal music streaming app built with Flutter.

- Spotify-style splash screen
- Home (trending), Search, Library tabs
- Mini player + full player, queue, shuffle, repeat
- Liked songs and custom playlists (saved on device)
- Popup dialogs instead of toasts
- Swappable music source layer (Jamendo by default, Creative Commons licensed)

## Setup

1. Get a free client ID at https://devportal.jamendo.com
2. Add it as a GitHub repo secret named `JAMENDO_CLIENT_ID`
3. Push to `main`. GitHub Actions builds the APK (Actions tab, then Artifacts)

Local run: `flutter run --dart-define=JAMENDO_CLIENT_ID=your_id`
