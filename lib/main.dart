import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';

import 'services/download_service.dart';
import 'services/jiosaavn_source.dart';
import 'services/library_service.dart';
import 'services/music_source.dart';
import 'services/player_service.dart';
import 'ui/splash_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.yuta.music.channel.audio',
    androidNotificationChannelName: 'YUTA Music playback',
    androidNotificationOngoing: true,
  );
  runApp(const YutaApp());
}

class YutaApp extends StatelessWidget {
  const YutaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MusicSource>(create: (_) => JioSaavnSource()),
        ChangeNotifierProvider(create: (_) => PlayerService()),
        ChangeNotifierProvider(create: (_) => LibraryService()..load()),
        ChangeNotifierProvider(create: (_) => DownloadService()..load()),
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
