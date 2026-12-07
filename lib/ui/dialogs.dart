import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/library_service.dart';

/// Popup dialog used everywhere instead of toasts/snackbars.
Future<void> showMessage(BuildContext context, String title, String message) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

Future<void> showCreatePlaylistDialog(BuildContext context) async {
  final controller = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('New playlist'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Playlist name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('Create'),
        ),
      ],
    ),
  );
  if (name == null || !context.mounted) return;
  final ok = context.read<LibraryService>().createPlaylist(name);
  await showMessage(
    context,
    ok ? 'Playlist created' : 'Could not create',
    ok ? '"${name.trim()}" is ready.' : 'Use a new, non-empty name.',
  );
}

Future<void> showAddToPlaylistDialog(BuildContext context, Track track) async {
  final lib = context.read<LibraryService>();
  if (lib.playlists.isEmpty) {
    await showMessage(
        context, 'No playlists', 'Create a playlist first in the Library tab.');
    return;
  }
  final picked = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Add to playlist'),
      children: [
        for (final name in lib.playlists.keys)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, name),
            child: Text(name),
          ),
      ],
    ),
  );
  if (picked == null || !context.mounted) return;
  final added = lib.addToPlaylist(picked, track);
  await showMessage(
    context,
    added ? 'Added' : 'Already there',
    added
        ? '"${track.title}" added to $picked.'
        : '"${track.title}" is already in $picked.',
  );
}
