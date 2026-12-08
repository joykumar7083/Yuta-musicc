import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/connectivity_service.dart';
import '../services/jiosaavn_source.dart';
import '../services/library_service.dart';
import '../services/music_source.dart';
import '../services/player_service.dart';
import 'animations.dart';
import 'collection_screen.dart';
import 'offline_screen.dart';
import 'recommendations.dart';
import 'settings_screen.dart';
import 'widgets.dart';
import 'yuta_logo.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late Future<List<Track>> _trending;
  ConnectivityService? _conn;
  bool _failed = false;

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
    final conn = context.read<ConnectivityService>();
    _conn = conn;
    conn.addListener(_onConn);
  }

  /// Reload the feed automatically when the internet comes back.
  void _onConn() {
    if (mounted && _failed && (_conn?.online ?? false)) _reload();
  }

  @override
  void dispose() {
    _conn?.removeListener(_onConn);
    super.dispose();
  }

  void _reload() =>
      setState(() => _trending = context.read<MusicSource>().trending());

  void _open(Widget page) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => page));

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 4, 0),
        child: Row(
          children: [
            const YutaLogo(),
            const Spacer(),
            IconButton(
              tooltip: 'Offline music',
              icon: const Icon(Icons.offline_pin_outlined),
              onPressed: () => _open(const OfflineScreen()),
            ),
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => _open(const SettingsScreen()),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryService>();
    final online = context.watch<ConnectivityService>().online;
    final src = context.read<MusicSource>();
    return FutureBuilder<List<Track>>(
      future: _trending,
      builder: (context, snap) {
        _failed = false;
        if (snap.connectionState != ConnectionState.done) {
          return const _HomeSkeleton();
        }
        if (snap.hasError) {
          _failed = true;
          if (!online) {
            return Column(
              children: [
                _header(),
                Expanded(
                  child: _OfflineHome(
                    onOpen: () => _open(const OfflineScreen()),
                    onRetry: _reload,
                  ),
                ),
              ],
            );
          }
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
            FadeSlideIn(child: _header()),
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
            const SmartRecommendations(),
            if (src is JioSaavnSource) ...[
              RefShelfLoader(
                key: const ValueKey('popular-artists'),
                title: 'Popular artists',
                circle: true,
                loader: () => popularArtists(src),
              ),
              RefShelfLoader(
                key: const ValueKey('new-albums'),
                title: 'New albums',
                loader: () => src.albumRefs('new hits'),
              ),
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

class _OfflineHome extends StatelessWidget {
  final VoidCallback onOpen;
  final VoidCallback onRetry;
  const _OfflineHome({required this.onOpen, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FadeSlideIn(
              child: Icon(Icons.cloud_off_rounded,
                  size: 64, color: Colors.white38),
            ),
            const SizedBox(height: 16),
            const FadeSlideIn(
              delay: Duration(milliseconds: 100),
              child: Text("You're offline",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 8),
            const FadeSlideIn(
              delay: Duration(milliseconds: 160),
              child: Text(
                'Your downloaded songs and the music on your phone still work.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, height: 1.4),
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.offline_bolt_rounded),
              label: const Text('Play offline music'),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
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
