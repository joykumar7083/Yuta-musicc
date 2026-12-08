import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/device_music_service.dart';
import '../services/download_service.dart';
import '../services/player_service.dart';
import 'animations.dart';
import 'device_songs_screen.dart';
import 'library_tab.dart';
import 'theme.dart';
import 'widgets.dart';

/// Everything that plays without internet: downloads + songs on the phone.
class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});

  Future<void> _play(BuildContext context, List<Track> all,
      {bool shuffle = false}) async {
    final p = context.read<PlayerService>();
    await p.playQueue(all, 0);
    if (shuffle && !p.shuffle) await p.toggleShuffle();
  }

  @override
  Widget build(BuildContext context) {
    final dl = context.watch<DownloadService>();
    final dev = context.watch<DeviceMusicService>();
    final seen = <String>{};
    final all = <Track>[
      for (final t in [...dl.downloaded, ...dl.localSongs, ...dev.songs])
        if (seen.add(t.id)) t,
    ];
    final bottom = MediaQuery.of(context).padding.bottom + 90;
    return Scaffold(
      appBar: AppBar(title: const Text('Offline Music')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(bottom: bottom),
        children: [
          FadeSlideIn(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [kGreen.withAlpha(90), kSurface],
                ),
                border: Border.all(color: kGreen.withAlpha(70)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.offline_bolt_rounded,
                          color: kGreen, size: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Offline mode',
                                style: TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w800)),
                            Text('${all.length} songs ready to play',
                                style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (all.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _play(context, all),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Play all'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _play(context, all, shuffle: true),
                            icon: const Icon(Icons.shuffle_rounded),
                            label: const Text('Shuffle'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const OfflineDownloadsScreen())),
                    icon: const Icon(Icons.download_done_rounded, size: 18),
                    label: Text('Downloads (${dl.downloaded.length})'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const DeviceSongsScreen())),
                    icon: const Icon(Icons.phone_android_rounded, size: 18),
                    label: Text('Phone (${dev.songs.length})'),
                  ),
                ),
              ],
            ),
          ),
          if (all.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  const Icon(Icons.music_off_rounded,
                      size: 52, color: Colors.white38),
                  const SizedBox(height: 12),
                  const Text(
                    'No offline songs yet. Download songs while you are online, or allow storage access to play the music on your phone.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const DeviceSongsScreen())),
                    icon: const Icon(Icons.folder_open_rounded),
                    label: const Text('Find songs on phone'),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < all.length; i++)
              TrackTile(
                track: all[i],
                onTap: () => context.read<PlayerService>().playQueue(all, i),
              ),
        ],
      ),
    );
  }
}
