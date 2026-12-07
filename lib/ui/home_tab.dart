import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/library_service.dart';
import '../services/music_source.dart';
import '../services/player_service.dart';
import 'animations.dart';
import 'widgets.dart';
import 'yuta_logo.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late Future<List<Track>> _trending;

  static const _shelves = <String, String>{
    'Pop picks': 'pop',
    'Electronic': 'electronic',
    'Chill and lounge': 'lounge',
    'Rock': 'rock',
    'Hip hop': 'hiphop',
    'Jazz': 'jazz',
  };

  @override
  void initState() {
    super.initState();
    _trending = context.read<MusicSource>().trending();
  }

  void _reload() =>
      setState(() => _trending = context.read<MusicSource>().trending());

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryService>();
    final src = context.read<MusicSource>();
    return FutureBuilder<List<Track>>(
      future: _trending,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const _HomeSkeleton();
        }
        if (snap.hasError) {
          return ErrorRetry(
            message: snap.error.toString().replaceFirst('Exception: ', ''),
            onRetry: _reload,
          );
        }
        final tracks = snap.data!;
        if (tracks.isEmpty) {
          return const Center(child: Text('No songs found'));
        }
        final quick = tracks.take(6).toList();
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).padding.bottom + 16),
          children: [
            const FadeSlideIn(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: YutaLogo(),
                ),
              ),
            ),
            FadeSlideIn(
              delay: const Duration(milliseconds: 90),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                child: Text(_greeting(),
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w800)),
              ),
            ),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 56,
              ),
              children: [
                for (var i = 0; i < quick.length; i++)
                  FadeSlideIn(
                    delay: Duration(milliseconds: 160 + i * 55),
                    child: PressScale(
                      onTap: () =>
                          context.read<PlayerService>().playQueue(tracks, i),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: ColoredBox(
                          color: const Color(0xFF2A2A2A),
                          child: Row(
                            children: [
                              Art(quick[i].imageUrl, size: 56, radius: 0),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(quick[i].title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (lib.recents.isNotEmpty) ...[
              const SectionTitle('Recently played'),
              ShelfList(lib.recents),
            ],
            const SectionTitle('Trending this week'),
            ShelfList(tracks),
            for (final e in _shelves.entries)
              TrackShelf(
                key: ValueKey(e.value),
                title: e.key,
                loader: () => src.byTag(e.value),
              ),
          ],
        );
      },
    );
  }
}

/// Pulsing skeleton shown while the home feed loads.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Align(alignment: Alignment.centerLeft, child: YutaLogo()),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 22, 16, 14),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SkeletonBox(width: 190, height: 28, radius: 8),
          ),
        ),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 56,
          ),
          children: [
            for (var i = 0; i < 6; i++) const SkeletonBox(radius: 6),
          ],
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 26, 16, 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SkeletonBox(width: 150, height: 22, radius: 6),
          ),
        ),
        const SkeletonShelf(),
      ],
    );
  }
}
