import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/player_service.dart';
import 'player_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerService>();
    final t = p.current;
    if (t == null) return const SizedBox.shrink();
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            fullscreenDialog: true, builder: (_) => const PlayerScreen()),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 4),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(8),
        ),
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
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(t.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 12)),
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
                final pos = snap.data?.inMilliseconds ?? 0;
                final total = (p.current?.duration ?? 0) * 1000;
                return LinearProgressIndicator(
                  value: total > 0 ? (pos / total).clamp(0.0, 1.0) : 0,
                  minHeight: 2,
                  color: kGreen,
                  backgroundColor: Colors.white12,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
