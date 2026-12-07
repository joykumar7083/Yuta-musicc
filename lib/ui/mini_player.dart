import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/player_service.dart';
import 'animations.dart';
import 'common.dart';
import 'player_screen.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerService>();
    final t = p.current;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => SizeTransition(
        sizeFactor: anim,
        axisAlignment: -1,
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: t == null
          ? const SizedBox.shrink(key: ValueKey('mini-empty'))
          : _MiniBody(key: const ValueKey('mini-body'), p: p, t: t),
    );
  }
}

class _MiniBody extends StatelessWidget {
  final PlayerService p;
  final Track t;
  const _MiniBody({super.key, required this.p, required this.t});

  @override
  Widget build(BuildContext context) {
    void open() => Navigator.push(
          context,
          slideUpRoute<void>(const PlayerScreen()),
        );
    final tint = colorFor(t.id, light: 0.25).withAlpha(200);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: GestureDetector(
        onTap: open,
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -200) open();
        },
        // Swipe the mini player left / right to skip tracks.
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -300) {
            HapticFeedback.lightImpact();
            p.next();
          } else if (v > 300) {
            HapticFeedback.lightImpact();
            p.previous();
          }
        },
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: tint),
          duration: const Duration(milliseconds: 500),
          builder: (_, c, child) =>
              Glass(radius: 14, sigma: 30, color: c ?? tint, child: child!),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.centerLeft,
                          children: [...previous, if (current != null) current],
                        ),
                        child: Row(
                          key: ValueKey(t.id),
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
                                          color: Colors.white70,
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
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
                        iconSize: 30,
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (c, a) => ScaleTransition(
                              scale: a,
                              child: FadeTransition(opacity: a, child: c)),
                          child: Icon(
                            p.playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            key: ValueKey(p.playing),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          p.togglePlay();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                StreamBuilder<Duration>(
                  stream: p.positionStream,
                  builder: (_, snap) {
                    final pos = (snap.data?.inMilliseconds ?? 0).toDouble();
                    final total = (t.duration * 1000).toDouble();
                    final v = total > 0
                        ? math.min(math.max(pos / total, 0.0), 1.0)
                        : 0.0;
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: v,
                        minHeight: 2,
                        color: Colors.white,
                        backgroundColor: Colors.white24,
                      ),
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
