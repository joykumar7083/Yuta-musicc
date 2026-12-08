import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'services/aggregated_music_source.dart';
import 'services/connectivity_service.dart';
import 'services/device_music_service.dart';
import 'services/download_service.dart';
import 'services/jiosaavn_source.dart';
import 'services/library_service.dart';
import 'services/music_source.dart';
import 'services/player_service.dart';
import 'services/settings_service.dart';
import 'services/yuta_audio_handler.dart';
import 'ui/splash_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final audioHandler = await AudioService.init(
    builder: YutaAudioHandler.new,
    config: AudioServiceConfig(
      androidNotificationChannelId: 'com.yuta.music.channel.audio.v3',
      androidNotificationChannelName: 'YUTA Music playback',
      androidNotificationChannelDescription: 'Playback controls for YUTA Music',
      androidNotificationIcon: 'mipmap/ic_launcher',
      notificationColor: kGreen,
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: false,
      androidNotificationClickStartsActivity: true,
      androidShowNotificationBadge: false,
    ),
  );
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  final settings = SettingsService();
  await settings.load();
  final legacySource = JioSaavnSource()..setQuality(settings.quality);
  final source = AggregatedMusicSource();
  runApp(YutaApp(
    settings: settings,
    source: source,
    legacySource: legacySource,
    audioHandler: audioHandler,
  ));
}

class YutaApp extends StatelessWidget {
  final SettingsService settings;
  final MusicSource source;
  final JioSaavnSource legacySource;
  final AudioHandler audioHandler;

  const YutaApp({
    super.key,
    required this.settings,
    required this.source,
    required this.legacySource,
    required this.audioHandler,
  });

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider<MusicSource>.value(value: source),
      Provider<JioSaavnSource>.value(value: legacySource),
      ChangeNotifierProvider<SettingsService>.value(value: settings),
      ChangeNotifierProvider(create: (_) => PlayerService(audioHandler)),
      ChangeNotifierProvider(create: (_) => LibraryService()..load()),
      ChangeNotifierProvider(create: (_) => DownloadService()..load()),
      ChangeNotifierProvider(create: (_) => ConnectivityService()),
      ChangeNotifierProvider(create: (_) => DeviceMusicService()..load()),
    ],
    child: MaterialApp(
      title: 'YUTA Music',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      scrollBehavior: const MaterialScrollBehavior().copyWith(physics: const BouncingScrollPhysics()),
      home: const SplashScreen(),
    ),
  );
}
