import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/library_service.dart';
import 'dialogs.dart';
import 'theme.dart';

class Art extends StatelessWidget {
  final String url;
  final double size;
  final double radius;
  const Art(this.url, {super.key, this.size = 48, this.radius = 6});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: kSurface,
      child: Icon(Icons.music_note, color: Colors.white38, size: size * 0.5),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? placeholder
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
            ),
    );
  }
}

class TrackTile extends StatelessWidget {
  final Track track;
  final VoidCallback onTap;
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryService>();
    final liked = lib.isLiked(track);
    return ListTile(
      onTap: onTap,
      leading: Art(track.imageUrl),
      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white60)),
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: Colors.white60),
        onSelected: (v) async {
          if (v == 'like') {
            final nowLiked = lib.toggleLike(track);
            await showMessage(
              context,
              nowLiked ? 'Liked' : 'Removed',
              nowLiked
                  ? '"${track.title}" added to Liked Songs.'
                  : '"${track.title}" removed from Liked Songs.',
            );
          } else if (v == 'playlist') {
            await showAddToPlaylistDialog(context, track);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
              value: 'like', child: Text(liked ? 'Unlike' : 'Like')),
          const PopupMenuItem(
              value: 'playlist', child: Text('Add to playlist')),
        ],
      ),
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
