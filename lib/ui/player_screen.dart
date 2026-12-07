import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../services/library_service.dart';
import '../services/player_service.dart';
import 'dialogs.dart';
import 'theme.dart';
import 'widgets.dart';

String _fmt(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerService>();
    final lib = context.watch<LibraryService>();
    final t = p.current;
    if (t == null) {
      return const Scaffold(body: Center(child: Text('Nothing playing')));
    }
    final liked = lib.isLiked(t);
    final screenW = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, size: 32),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Now playing', style: TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            icon: const Icon(Icons.queue_music),
            onPressed: () => showModalBottomSheet(
              context: context,
              backgroundColor: kSurface,
              builder: (_) => const QueueSheet(),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const Spacer(),
            Art(t.imageUrl, size: screenW - 48, radius: 12),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                      Text(t.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white60)),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(liked ? Icons.favorite : Icons.favorite_border,
                      color: liked ? kGreen : Colors.white),
                  onPressed: () async {
                    final now = lib.toggleLike(t);
                    await showMessage(
                      context,
                      now ? 'Liked' : 'Removed',
                      now
                          ? '"${t.title}" added to Liked Songs.'
                          : '"${t.title}" removed from Liked Songs.',
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            StreamBuilder<Duration>(
              stream: p.positionStream,
              builder: (_, posSnap) {
                return StreamBuilder<Duration?>(
                  stream: p.durationStream,
                  builder: (_, durSnap) {
                    final pos = posSnap.data ?? Duration.zero;
                    final dur = durSnap.data ??
                        Duration(seconds: t.duration);
                    final max = dur.inMilliseconds.toDouble();
                    final val = pos.inMilliseconds
                        .toDouble()
                        .clamp(0.0, max > 0 ? max : 1.0);
                    return Column(
                      children: [
                        Slider(
                          value: val,
                          max: max > 0 ? max : 1.0,
                          activeColor: kGreen,
                          inactiveColor: Colors.white24,
                          onChanged: (v) =>
                              p.seek(Duration(milliseconds: v.toInt())),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_fmt(pos),
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.white60)),
                            Text(_fmt(dur),
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.white60)),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Icon(Icons.shuffle,
                      color: p.shuffle ? kGreen : Colors.white),
                  onPressed: p.toggleShuffle,
                ),
                IconButton(
                  iconSize: 38,
                  icon: const Icon(Icons.skip_previous),
                  onPressed: p.previous,
                ),
                p.loading
                    ? const SizedBox(
                        width: 64,
                        height: 64,
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ))
                    : IconButton.filled(
                        iconSize: 40,
                        style: IconButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black),
                        icon: Icon(p.playing ? Icons.pause : Icons.play_arrow),
                        onPressed: p.togglePlay,
                      ),
                IconButton(
                  iconSize: 38,
                  icon: const Icon(Icons.skip_next),
                  onPressed: () => p.next(),
                ),
                IconButton(
                  icon: Icon(
                    p.loop == LoopMode.one ? Icons.repeat_one : Icons.repeat,
                    color: p.loop == LoopMode.off ? Colors.white : kGreen,
                  ),
                  onPressed: p.cycleLoop,
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class QueueSheet extends StatelessWidget {
  const QueueSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerService>();
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Queue',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: p.queue.length,
              itemBuilder: (_, i) {
                final t = p.queue[i];
                final isCurrent = i == p.index;
                return ListTile(
                  leading: Art(t.imageUrl),
                  title: Text(t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: isCurrent ? kGreen : null)),
                  subtitle: Text(t.artist,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: isCurrent
                      ? const Icon(Icons.equalizer, color: kGreen)
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => p.removeFromQueue(i),
                        ),
                  onTap: () => p.playQueue(p.queue, i),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
