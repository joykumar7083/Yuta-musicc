import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';

import 'services/connectivity_service.dart';
import 'services/device_music_service.dart';
import 'services/download_service.dart';
import 'services/jiosaavn_source.dart';
import 'services/library_service.dart';
import 'services/music_source.dart';
import 'services/player_service.dart';
import 'services/settings_service.dart';
import 'ui/splash_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.yuta.music.channel.audio.v2',
    androidNotificationChannelName: 'YUTA Music playback',
    androidNotificationChannelDescription:
        'Playback controls for YUTA Music',
    // Keep the media notification persistent while playback is active.
    // This exposes play/pause/previous/next controls in the notification shade.
    androidNotificationOngoing: true,
    // Keep the media service foreground while paused; the user can resume from
    // the notification without reopening the app.
    androidStopForegroundOnPause: false,
    // Use the generated Android launcher resource as the notification small icon.
    // This avoids a missing/stripped custom drawable preventing startForeground().
    androidNotificationIcon: 'mipmap/ic_launcher',
    notificationColor: kGreen,
    // Load artwork for the system media notification when available.
    preloadArtwork: true,
    androidNotificationClickStartsActivity: true,
  );
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  final settings = SettingsService();
  await settings.load();
  final source = JioSaavnSource()..setQuality(settings.quality);
  runApp(YutaApp(settings: settings, source: source));
}

class YutaApp extends StatelessWidget {
  final SettingsService settings;
  final JioSaavnSource source;
  const YutaApp({super.key, required this.settings, required this.source});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MusicSource>.value(value: source),
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider(create: (_) => PlayerService()),
        ChangeNotifierProvider(create: (_) => LibraryService()..load()),
        ChangeNotifierProvider(create: (_) => DownloadService()..load()),
        ChangeNotifierProvider(create: (_) => ConnectivityService()),
        ChangeNotifierProvider(create: (_) => DeviceMusicService()..load()),
      ],
      child: MaterialApp(
        title: 'YUTA Music',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        scrollBehavior: const MaterialScrollBehavior()
            .copyWith(physics: const BouncingScrollPhysics()),
        home: const SplashScreen(),
      ),
    );
  }
}
