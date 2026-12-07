import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import 'dialogs.dart';
import 'theme.dart';
import 'widgets.dart';

class LibraryTab extends StatelessWidget {
  const LibraryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryService>();
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text('Your Library',
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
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
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              gradient: const LinearGradient(
                  colors: [Color(0xFF4A2BD9), Color(0xFF9D8CF0)]),
            ),
            child: const Icon(Icons.favorite, color: Colors.white),
          ),
          title: const Text('Liked Songs'),
          subtitle: Text('${lib.liked.length} songs'),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TrackListScreen(title: 'Liked Songs'),
            ),
          ),
        ),
        for (final name in lib.playlists.keys)
          ListTile(
            leading: Container(
              width: 48,
              height: 48,
              color: kSurface,
              child: const Icon(Icons.queue_music, color: Colors.white54),
            ),
            title: Text(name),
            subtitle: Text('${lib.playlists[name]!.length} songs'),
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
                  child: FilledButton.icon(
                    onPressed: () {
                      final p = context.read<PlayerService>();
                      if (!p.shuffle) p.toggleShuffle();
                      p.playQueue(tracks, 0);
                    },
                    icon: const Icon(Icons.shuffle),
                    label: const Text('Shuffle play'),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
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
