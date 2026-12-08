import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/device_music_service.dart';
import '../services/download_service.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import 'device_songs_screen.dart';
import 'dialogs.dart';
import 'common.dart';
import 'offline_screen.dart';
import 'settings_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class LibraryTab extends StatelessWidget {
  const LibraryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryService>();
    final dl = context.watch<DownloadService>();
    final dev = context.watch<DeviceMusicService>();
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text('Your Library',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen())),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => showCreatePlaylistDialog(context),
              ),
            ],
          ),
        ),
        ListTile(
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              gradient: const LinearGradient(
                  colors: [Color(0xFF4A2BD9), Color(0xFF9D8CF0)]),
            ),
            child: const Icon(Icons.favorite, color: Colors.white),
          ),
          title: const Text('Liked Songs'),
          subtitle: Text('Playlist \u2022 ${lib.liked.length} songs'),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TrackListScreen(title: 'Liked Songs'),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: _LibraryAction(
                  icon: Icons.download_done,
                  title: 'Offline downloads',
                  subtitle: '${dl.downloaded.length} songs saved',
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const OfflineDownloadsScreen())),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LibraryAction(
                  icon: Icons.phone_android,
                  title: 'On this device',
                  subtitle: dev.granted
                      ? '${dev.songs.length + dl.localSongs.length} songs'
                      : 'Tap to allow access',
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const DeviceSongsScreen())),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: OutlinedButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const OfflineScreen())),
            icon: const Icon(Icons.offline_bolt_rounded),
            label: const Text('Offline Music'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: OutlinedButton.icon(
            onPressed: () => context.read<DownloadService>().pickLocalSongs(),
            icon: const Icon(Icons.add),
            label: const Text('Add songs from phone storage'),
          ),
        ),
        for (final name in lib.playlists.keys)
          ListTile(
            leading: Container(
              width: 52,
              height: 52,
              color: kSurface,
              child: const Icon(Icons.queue_music, color: Colors.white54),
            ),
            title: Text(name),
            subtitle: Text('Playlist \u2022 ${lib.playlists[name]!.length} songs'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TrackListScreen(title: name, playlist: name),
              ),
            ),
          ),
        if (lib.playlists.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Tap + to create your first playlist',
                style: TextStyle(color: Colors.white54)),
          ),
      ],
    );
  }
}

class _LibraryAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _LibraryAction({required this.icon, required this.title,
    required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: kSurface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: const Color(0xFF1DB954), size: 24),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.white60)),
        ]),
      ),
    ),
  );
}

class OfflineDownloadsScreen extends StatelessWidget {
  const OfflineDownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<DownloadService>();
    final active = service.tasks.values
        .where((t) => t.state != DownloadState.completed).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Offline downloads')),
      body: ListView(
        children: [
          if (active.isNotEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text('DOWNLOAD MANAGER',
                style: TextStyle(fontSize: 11, letterSpacing: 1.2,
                  color: Colors.white54, fontWeight: FontWeight.w700)),
            ),
          for (final task in active) _DownloadProgressCard(task: task),
          if (service.downloaded.isNotEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, 4),
              child: Text('SAVED FOR OFFLINE',
                style: TextStyle(fontSize: 11, letterSpacing: 1.2,
                  color: Colors.white54, fontWeight: FontWeight.w700)),
            ),
          for (final track in service.downloaded)
            ListTile(
              leading: Art(track.imageUrl),
              title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(track.artist),
              onTap: () => context.read<PlayerService>()
                  .playQueue(service.downloaded, service.downloaded.indexOf(track)),
              trailing: IconButton(
                tooltip: 'Delete download',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => service.removeDownload(track),
              ),
            ),
          if (active.isEmpty && service.downloaded.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('No offline songs yet. Search a song and tap the download icon.')),
            ),
        ],
      ),
    );
  }
}

class _DownloadProgressCard extends StatelessWidget {
  final DownloadTask task;
  const _DownloadProgressCard({required this.task});

  @override
  Widget build(BuildContext context) {
    final service = context.read<DownloadService>();
    final failed = task.state == DownloadState.failed ||
        task.state == DownloadState.cancelled;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      color: kSurface,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Art(task.track.imageUrl, size: 42),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(task.track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(task.etaLabel, style: const TextStyle(fontSize: 11, color: Colors.white60)),
            ])),
            if (task.state == DownloadState.downloading)
              IconButton(icon: const Icon(Icons.close), tooltip: 'Cancel',
                onPressed: () => service.cancel(task.track.id))
            else
              IconButton(icon: const Icon(Icons.refresh), tooltip: 'Retry',
                onPressed: () => service.retry(task.track.id)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: task.total > 0 ? task.progress : null,
              minHeight: 7,
              backgroundColor: Colors.white12,
              color: failed ? Colors.orange : const Color(0xFF1DB954),
            ),
          ),
          const SizedBox(height: 7),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${(task.progress * 100).toStringAsFixed(0)}%  \u2022  ${task.receivedLabel} / ${task.totalLabel}',
              style: const TextStyle(fontSize: 11, color: Colors.white70)),
            Text(task.etaLabel, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          ]),
          if (task.error != null)
            Padding(padding: const EdgeInsets.only(top: 6),
              child: Text(task.error!, style: const TextStyle(fontSize: 11, color: Colors.orangeAccent))),
        ]),
      ),
    );
  }
}

class LocalSongsScreen extends StatelessWidget {
  const LocalSongsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<DownloadService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('On this device'),
        actions: [
          IconButton(
            tooltip: 'Add audio files',
            icon: const Icon(Icons.add),
            onPressed: () => service.pickLocalSongs(),
          ),
        ],
      ),
      body: service.localSongs.isEmpty
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.library_music_outlined, size: 48, color: Colors.white38),
              const SizedBox(height: 12),
              const Text('No local songs added'),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => service.pickLocalSongs(),
                icon: const Icon(Icons.folder_open),
                label: const Text('Browse phone storage'),
              ),
            ]))
          : ListView.builder(
              itemCount: service.localSongs.length,
              itemBuilder: (_, i) {
                final track = service.localSongs[i];
                return Dismissible(
                  key: ValueKey(track.id),
                  background: Container(color: Colors.redAccent,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.delete, color: Colors.white)),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => service.removeLocalSong(track),
                  child: TrackTile(
                    track: track,
                    onTap: () => context.read<PlayerService>()
                        .playQueue(service.localSongs, i),
                  ),
                );
              },
            ),
    );
  }
}

class TrackListScreen extends StatelessWidget {
  final String title;
  final String? playlist; // null means Liked Songs
  const TrackListScreen({super.key, required this.title, this.playlist});

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryService>();
    final List<Track> tracks =
        playlist == null ? lib.liked : (lib.playlists[playlist] ?? []);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (playlist != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete playlist?'),
                    content: Text('"$title" will be removed.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Delete')),
                    ],
                  ),
                );
                if (ok == true && context.mounted) {
                  lib.deletePlaylist(playlist!);
                  Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: tracks.isEmpty
          ? const Center(
              child: Text('Nothing here yet',
                  style: TextStyle(color: Colors.white54)))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            final p = context.read<PlayerService>();
                            p.playQueue(tracks, 0);
                          },
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Play'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final p = context.read<PlayerService>();
                            await p.playQueue(tracks, 0);
                            if (!p.shuffle) await p.toggleShuffle();
                          },
                          icon: const Icon(Icons.shuffle),
                          label: const Text('Shuffle'),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: tracks.length,
                    itemBuilder: (_, i) => TrackTile(
                      track: tracks[i],
                      onTap: () =>
                          context.read<PlayerService>().playQueue(tracks, i),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
