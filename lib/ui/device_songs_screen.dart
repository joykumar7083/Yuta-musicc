import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/device_music_service.dart';
import '../services/download_service.dart';
import '../services/player_service.dart';
import 'animations.dart';
import 'glass_dialog.dart';
import 'theme.dart';
import 'widgets.dart';

/// All songs found on the phone (after storage permission is allowed).
class DeviceSongsScreen extends StatefulWidget {
  const DeviceSongsScreen({super.key});

  @override
  State<DeviceSongsScreen> createState() => _DeviceSongsScreenState();
}

class _DeviceSongsScreenState extends State<DeviceSongsScreen> {
  String _filter = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final d = context.read<DeviceMusicService>();
      if (d.granted && d.lastScan == null && !d.scanning) d.scan();
    });
  }

  Future<void> _allow() async {
    final d = context.read<DeviceMusicService>();
    final ok = await d.requestAccess();
    if (ok || !mounted) return;
    await showIosDialog(
      context,
      icon: Icons.folder_off_rounded,
      iconColor: Colors.orangeAccent,
      title: 'Permission needed',
      message:
          'Storage access is off. Open Settings and allow Music / Storage for YUTA Music to see the songs on your phone.',
      dismissible: true,
      actions: [
        IosAction('Open Settings', primary: true, onTap: d.openSettings),
        const IosAction('Not Now'),
      ],
    );
  }

  Future<void> _playAll(List<Track> list, {bool shuffle = false}) async {
    final p = context.read<PlayerService>();
    await p.playQueue(list, 0);
    if (shuffle && !p.shuffle) await p.toggleShuffle();
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<DeviceMusicService>();
    final dl = context.watch<DownloadService>();
    final seen = <String>{};
    final all = <Track>[
      for (final t in [...d.songs, ...dl.localSongs])
        if (seen.add(t.id)) t,
    ];
    final q = _filter.toLowerCase();
    final shown = q.isEmpty
        ? all
        : all
            .where((t) =>
                t.title.toLowerCase().contains(q) ||
                t.artist.toLowerCase().contains(q))
            .toList();
    final bottom = MediaQuery.of(context).padding.bottom + 90;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Songs on this device'),
        actions: [
          if (d.granted)
            d.scanning
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    tooltip: 'Scan again',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: d.scan,
                  ),
        ],
      ),
      body: !d.granted ? _permissionView(context, dl) : _list(context, d, all, shown, bottom),
    );
  }

  Widget _permissionView(BuildContext context, DownloadService dl) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeSlideIn(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: kGreen.withAlpha(36),
                  boxShadow: [
                    BoxShadow(color: kGreen.withAlpha(60), blurRadius: 36),
                  ],
                ),
                child: const Icon(Icons.library_music_rounded,
                    color: kGreen, size: 46),
              ),
            ),
            const SizedBox(height: 22),
            const FadeSlideIn(
              delay: Duration(milliseconds: 100),
              child: Text('Find your music',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 10),
            const FadeSlideIn(
              delay: Duration(milliseconds: 160),
              child: Text(
                'Allow storage access and YUTA Music will show every song saved on your phone.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, height: 1.4),
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _allow,
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text('Allow access'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: dl.pickLocalSongs,
              child: const Text('Pick songs manually instead'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, DeviceMusicService d, List<Track> all,
      List<Track> shown, double bottom) {
    if (d.scanning && all.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Scanning your phone for songs\u2026',
                style: TextStyle(color: Colors.white60)),
          ],
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _filter = v.trim()),
            decoration: InputDecoration(
              hintText: 'Search ${all.length} songs',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white12,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        if (shown.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _playAll(shown),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _playAll(shown, shuffle: true),
                    icon: const Icon(Icons.shuffle_rounded),
                    label: const Text('Shuffle'),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(bottom: bottom),
            itemCount: shown.length + 1,
            itemBuilder: (_, i) {
              if (i == shown.length) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (shown.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text('No songs found',
                              style: TextStyle(color: Colors.white54)),
                        ),
                      OutlinedButton.icon(
                        onPressed: d.requestFullAccess,
                        icon: const Icon(Icons.folder_special_rounded, size: 18),
                        label: const Text('Can\'t see all songs? Allow full access'),
                      ),
                    ],
                  ),
                );
              }
              return TrackTile(
                track: shown[i],
                onTap: () => context.read<PlayerService>().playQueue(shown, i),
              );
            },
          ),
        ),
      ],
    );
  }
}
