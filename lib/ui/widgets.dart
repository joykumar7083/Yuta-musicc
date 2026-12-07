import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/download_service.dart';
import '../services/player_service.dart';
import 'animations.dart';
import 'common.dart';
import 'sheets.dart';
import 'theme.dart';

export 'common.dart';

class TrackTile extends StatelessWidget {
  final Track track;
  final VoidCallback onTap;
  const TrackTile({super.key, required this.track, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final playing =
        context.select<PlayerService, bool>((p) => p.current?.id == track.id);
    final isPlaying = context.select<PlayerService, bool>((p) => p.playing);
    final downloads = context.watch<DownloadService>();
    final task = downloads.tasks[track.id];
    final offline = downloads.isDownloaded(track);
    final localFile = track.audioUrl.startsWith('/') || track.audioUrl.startsWith('file:');
    return ListTile(
      onTap: onTap,
      onLongPress: () => showTrackSheet(context, track),
      leading: Art(track.imageUrl),
      title: Text(track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: playing ? kGreen : null)),
      subtitle: Text(track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white60)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (playing)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: EqualizerBars(active: isPlaying, size: 16),
            ),
          if (offline)
            const Icon(Icons.download_done, color: Color(0xFF1DB954), size: 21)
          else if (localFile)
            const Icon(Icons.phone_android, color: Colors.white54, size: 21)
          else if (task?.state == DownloadState.downloading)
            const SizedBox(width: 22, height: 22,
              child: CircularProgressIndicator(strokeWidth: 2))
          else
            IconButton(
              tooltip: 'Download for offline',
              icon: const Icon(Icons.download_for_offline_outlined),
              onPressed: () => downloads.download(track),
            ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white60),
            onPressed: () => showTrackSheet(context, track),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
        child: Text(text,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      );
}

class ShelfList extends StatelessWidget {
  final List<Track> tracks;
  const ShelfList(this.tracks, {super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 204,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: tracks.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final t = tracks[i];
          return PressScale(
            onTap: () => context.read<PlayerService>().playQueue(tracks, i),
            onLongPress: () => showTrackSheet(context, t),
            child: SizedBox(
              width: 140,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Art(t.imageUrl, size: 140, radius: 8),
                  const SizedBox(height: 8),
                  Text(t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  Text(t.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.white60)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class TrackShelf extends StatefulWidget {
  final String title;
  final Future<List<Track>> Function() loader;
  const TrackShelf({super.key, required this.title, required this.loader});

  @override
  State<TrackShelf> createState() => _TrackShelfState();
}

class _TrackShelfState extends State<TrackShelf> {
  late final Future<List<Track>> _f = widget.loader();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Track>>(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(widget.title),
              const SkeletonShelf(),
            ],
          );
        }
        if (snap.hasError || (snap.data ?? []).isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [SectionTitle(widget.title), ShelfList(snap.data!)],
        );
      },
    );
  }
}

class ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorRetry({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 48, color: Colors.white38),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
