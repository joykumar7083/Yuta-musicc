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
    androidNotificationChannelId: 'com.yuta.music.channel.audio',
    androidNotificationChannelName: 'YUTA Music playback',
    androidNotificationChannelDescription:
        'Playback controls for YUTA Music',
    // Not ongoing: the notification can be dismissed once playback is paused.
    androidNotificationOngoing: false,
    // Keep the service in the foreground while paused, so the song card stays
    // in the notification bar and playback is not killed when the app is
    // minimised or swiped away.
    androidStopForegroundOnPause: false,
    // Monochrome YUTA icon + brand colour in the notification / lock screen.
    androidNotificationIcon: 'drawable/ic_notification',
    notificationColor: kGreen,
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
