import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/player_service.dart';
import 'common.dart';
import 'player_screen.dart';
import 'theme.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerService>();
    final t = p.current;
    if (t == null) return const SizedBox.shrink();
    void open() => Navigator.push(
          context,
          MaterialPageRoute(
              fullscreenDialog: true, builder: (_) => const PlayerScreen()),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: GestureDetector(
        onTap: open,
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -200) open();
        },
        child: Glass(
          radius: 14,
          sigma: 30,
          color: colorFor(t.id, light: 0.25).withAlpha(200),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Art(t.imageUrl, size: 44),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          Text(t.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    if (p.loading)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    else
                      IconButton(
                        icon: Icon(p.playing ? Icons.pause : Icons.play_arrow),
                        onPressed: p.togglePlay,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                StreamBuilder<Duration>(
                  stream: p.positionStream,
                  builder: (_, snap) {
                    final pos = (snap.data?.inMilliseconds ?? 0).toDouble();
                    final total = (t.duration * 1000).toDouble();
                    final v = total > 0 ? math.min(math.max(pos / total, 0.0), 1.0) : 0.0;
                    return LinearProgressIndicator(
                      value: v,
                      minHeight: 2,
                      color: Colors.white,
                      backgroundColor: Colors.white24,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
