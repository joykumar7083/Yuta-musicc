import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../services/library_service.dart';
import '../services/player_service.dart';
import 'animations.dart';
import 'common.dart';
import 'dialogs.dart';
import 'sheets.dart';
import 'theme.dart';
import 'yuta_logo.dart';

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
    final tint = colorFor(t.id, light: 0.34);
    final speedText = p.speed == p.speed.roundToDouble()
        ? p.speed.toStringAsFixed(0)
        : '${p.speed}';

    void swipeTracks(DragEndDetails d) {
      final v = d.primaryVelocity ?? 0;
      if (v < -300) {
        HapticFeedback.lightImpact();
        p.next();
      } else if (v > 300) {
        HapticFeedback.lightImpact();
        p.previous();
      }
    }

    return GestureDetector(
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 300) Navigator.pop(context);
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.keyboard_arrow_down, size: 32),
            onPressed: () => Navigator.pop(context),
          ),
          centerTitle: true,
          title: const YutaWordmark(fontSize: 12),
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: _Backdrop(id: t.id, imageUrl: t.imageUrl, tint: tint),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const Spacer(),
                    // Artwork "breathes": full size while playing, shrinks on pause.
                    GestureDetector(
                      onHorizontalDragEnd: swipeTracks,
                      child: AnimatedScale(
                        scale: p.playing ? 1.0 : 0.88,
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 350),
                          transitionBuilder: (c, a) => FadeTransition(
                            opacity: a,
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.94, end: 1.0)
                                  .animate(a),
                              child: c,
                            ),
                          ),
                          child: Container(
                            key: ValueKey(t.id),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: tint.withAlpha(120),
                                  blurRadius: 40,
                                  offset: const Offset(0, 18),
                                ),
                              ],
                            ),
                            child: Art(t.imageUrl, size: screenW - 56, radius: 14),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.centerLeft,
                              children: [
                                ...previous,
                                if (current != null) current,
                              ],
                            ),
                            child: Column(
                              key: ValueKey(t.id),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800)),
                                Text(t.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        const TextStyle(color: Colors.white70)),
                              ],
                            ),
                          ),
                        ),
                        _HeartButton(
                          liked: liked,
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            final now = lib.toggleLike(t);
                            showMessage(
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
                    const SizedBox(height: 4),
                    StreamBuilder<Duration>(
                      stream: p.positionStream,
                      builder: (_, posSnap) {
                        return StreamBuilder<Duration?>(
                          stream: p.durationStream,
                          builder: (_, durSnap) {
                            final pos = posSnap.data ?? Duration.zero;
                            final dur =
                                durSnap.data ?? Duration(seconds: t.duration);
                            final maxV =
                                math.max(dur.inMilliseconds.toDouble(), 1.0);
                            final val = math.min(
                                math.max(pos.inMilliseconds.toDouble(), 0.0),
                                maxV);
                            return Column(
                              children: [
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 6),
                                    overlayShape: SliderComponentShape.noOverlay,
                                  ),
                                  child: Slider(
                                    value: val,
                                    max: maxV,
                                    activeColor: Colors.white,
                                    inactiveColor: Colors.white24,
                                    onChanged: (v) => p.seek(
                                        Duration(milliseconds: v.toInt())),
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 16),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_fmt(pos),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.white60)),
                                      Text(_fmt(dur),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.white60)),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(Icons.shuffle,
                              color: p.shuffle ? kGreen : Colors.white),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            p.toggleShuffle();
                          },
                        ),
                        IconButton(
                          iconSize: 40,
                          icon: const Icon(Icons.skip_previous),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            p.previous();
                          },
                        ),
                        p.loading
                            ? const SizedBox(
                                width: 68,
                                height: 68,
                                child: Padding(
                                  padding: EdgeInsets.all(18),
                                  child: CircularProgressIndicator(),
                                ))
                            : IconButton.filled(
                                iconSize: 42,
                                style: IconButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black),
                                icon: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  transitionBuilder: (c, a) =>
                                      ScaleTransition(scale: a, child: c),
                                  child: Icon(
                                    p.playing ? Icons.pause : Icons.play_arrow,
                                    key: ValueKey(p.playing),
                                  ),
                                ),
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  p.togglePlay();
                                },
                              ),
                        IconButton(
                          iconSize: 40,
                          icon: const Icon(Icons.skip_next),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            p.next();
                          },
                        ),
                        IconButton(
                          icon: Icon(
                            p.loop == LoopMode.one
                                ? Icons.repeat_one
                                : Icons.repeat,
                            color:
                                p.loop == LoopMode.off ? Colors.white : kGreen,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            p.cycleLoop();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () => showSpeedSheet(context),
                          child: Text('${speedText}x',
                              style: TextStyle(
                                  color:
                                      p.speed == 1.0 ? Colors.white : kGreen)),
                        ),
                        StreamBuilder<int>(
                          stream: Stream.periodic(
                              const Duration(seconds: 1), (i) => i),
                          builder: (_, __) {
                            final label = p.sleepLabel;
                            final c = label != null ? kGreen : Colors.white;
                            return TextButton.icon(
                              onPressed: () => showSleepTimerSheet(context),
                              icon: Icon(Icons.bedtime_outlined, color: c),
                              label: Text(label ?? 'Sleep',
                                  style: TextStyle(color: c)),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.queue_music),
                          onPressed: () => showModalBottomSheet(
                            context: context,
                            backgroundColor: kSurface,
                            shape: const RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.vertical(top: Radius.circular(20)),
                            ),
                            builder: (_) => SizedBox(
                              height: MediaQuery.of(context).size.height * 0.7,
                              child: const QueueSheet(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Blurred album-art backdrop that cross-fades between songs.
class _Backdrop extends StatelessWidget {
  final String id;
  final String imageUrl;
  final Color tint;
  const _Backdrop(
      {required this.id, required this.imageUrl, required this.tint});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: ClipRect(
        key: ValueKey(id),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl.isNotEmpty)
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [tint.withAlpha(150), kBg.withAlpha(225), kBg],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Heart with a springy bounce when tapped.
class _HeartButton extends StatefulWidget {
  final bool liked;
  final VoidCallback onTap;
  const _HeartButton({required this.liked, required this.onTap});

  @override
  State<_HeartButton> createState() => _HeartButtonState();
}

class _HeartButtonState extends State<_HeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 1.0, end: 1.4)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 1.4, end: 1.0)
          .chain(CurveTween(curve: Curves.elasticOut)),
      weight: 60,
    ),
  ]).animate(_c);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: IconButton(
        icon: Icon(
          widget.liked ? Icons.favorite : Icons.favorite_border,
          color: widget.liked ? kGreen : Colors.white,
        ),
        onPressed: () {
          widget.onTap();
          _c.forward(from: 0);
        },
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
                      ? EqualizerBars(active: p.playing)
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => p.removeFromQueue(i),
                        ),
                  onTap: () => p.jumpTo(i),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
