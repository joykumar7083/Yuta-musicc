import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/download_service.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import 'collection_screen.dart';
import 'common.dart';
import 'dialogs.dart';

Future<T?> showGlassSheet<T>(
    BuildContext context, Widget Function(BuildContext) builder) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(8),
      child: Glass(
        radius: 20,
        sigma: 30,
        color: const Color(0xE61E1E1E),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(child: builder(ctx)),
        ),
      ),
    ),
  );
}

Widget _sheetTitle(String text) => Padding(
      padding: const EdgeInsets.all(16),
      child: Text(text,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
    );

Future<void> showSleepTimerSheet(BuildContext context) {
  final p = context.read<PlayerService>();
  return showGlassSheet<void>(context, (ctx) {
    Widget item(String label, VoidCallback onTap) => ListTile(
          title: Text(label),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.pop(ctx);
            onTap();
          },
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetTitle('Sleep timer'),
        for (final m in [15, 30, 45, 60])
          item('$m minutes', () {
            p.setSleepTimer(Duration(minutes: m));
            showMessage(context, 'Sleep timer set',
                'Music will stop in $m minutes.');
          }),
        item('End of track', () {
          p.sleepAfterTrack();
          showMessage(context, 'Sleep timer set',
              'Music will stop when this song ends.');
        }),
        if (p.sleepLabel != null)
          item('Turn off timer', () {
            p.cancelSleep();
            showMessage(context, 'Sleep timer off', 'The timer was cancelled.');
          }),
        const SizedBox(height: 8),
      ],
    );
  });
}

Future<void> showSpeedSheet(BuildContext context) {
  final p = context.read<PlayerService>();
  return showGlassSheet<void>(context, (ctx) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sheetTitle('Playback speed'),
        for (final s in [0.75, 1.0, 1.25, 1.5, 2.0])
          ListTile(
            title: Text('${s}x'),
            trailing: p.speed == s
                ? const Icon(Icons.check, color: Color(0xFF1DB954))
                : null,
            onTap: () {
              HapticFeedback.selectionClick();
              p.setSpeed(s);
              Navigator.pop(ctx);
            },
          ),
        const SizedBox(height: 8),
      ],
    );
  });
}

Future<void> showTrackSheet(BuildContext context, Track t) {
  final lib = context.read<LibraryService>();
  final p = context.read<PlayerService>();
  return showGlassSheet<void>(context, (ctx) {
    final liked = lib.isLiked(t);
    Widget item(IconData icon, String label, VoidCallback onTap) => ListTile(
          leading: Icon(icon),
          title: Text(label),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.pop(ctx);
            onTap();
          },
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: Art(t.imageUrl),
          title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(t.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        const Divider(height: 1),
        item(
          liked ? Icons.favorite : Icons.favorite_border,
          liked ? 'Remove from Liked Songs' : 'Add to Liked Songs',
          () {
            final now = lib.toggleLike(t);
            showMessage(
              context,
              now ? 'Liked' : 'Removed',
              now
                  ? '\"${t.title}\" added to Liked Songs.'
                  : '\"${t.title}\" removed from Liked Songs.',
            );
          },
        ),
        item(Icons.playlist_add, 'Add to playlist',
            () => showAddToPlaylistDialog(context, t)),
        if (t.audioUrl.startsWith('http') && t.artist.isNotEmpty)
          item(Icons.person_outline, 'Go to artist',
              () => openArtistByName(context, t.artist)),
        if (t.audioUrl.startsWith('http') &&
            !context.read<DownloadService>().isDownloaded(t))
          item(Icons.download_for_offline, 'Download for offline',
              () => context.read<DownloadService>().download(t)),
        item(Icons.queue_play_next, 'Play next', () async {
          await p.playNext(t);
          if (context.mounted) {
            showMessage(context, 'Play next', '\"${t.title}\" will play next.');
          }
        }),
        item(Icons.add_to_queue, 'Add to queue', () async {
          await p.addToQueue(t);
          if (context.mounted) {
            showMessage(context, 'Added to queue', '\"${t.title}\" is in your queue.');
          }
        }),
        const SizedBox(height: 8),
      ],
    );
  });
}
