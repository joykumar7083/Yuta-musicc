import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/collection.dart';
import '../models/track.dart';
import '../services/jiosaavn_source.dart';
import '../services/library_service.dart';
import '../services/music_source.dart';
import 'animations.dart';
import 'collection_screen.dart';
import 'theme.dart';
import 'widgets.dart';

/// Popular artists shelf for the home page.
Future<List<CollectionRef>> popularArtists(JioSaavnSource s) async {
  const names = [
    'Arijit Singh', 'Taylor Swift', 'The Weeknd', 'Shreya Ghoshal',
    'Ed Sheeran', 'Atif Aslam', 'Dua Lipa', 'Badshah',
  ];
  final found = await Future.wait<CollectionRef?>(
    names.map<Future<CollectionRef?>>((n) async {
      try {
        final r = await s.artistRefs(n);
        return r.isEmpty ? null : r.first;
      } catch (_) {
        return null;
      }
    }),
  );
  return found.whereType<CollectionRef>().toList();
}

class _Picks {
  final List<Track> mixed;
  final Track? seed;
  final List<Track> because;
  final List<CollectionRef> artists;
  const _Picks(this.mixed, this.seed, this.because, this.artists);
}

/// "Made for you": built from the songs you play and like.
class SmartRecommendations extends StatefulWidget {
  const SmartRecommendations({super.key});

  @override
  State<SmartRecommendations> createState() => _SmartRecommendationsState();
}

class _SmartRecommendationsState extends State<SmartRecommendations> {
  Future<_Picks>? _future;

  List<Track> _seeds() {
    final lib = context.read<LibraryService>();
    final ids = <String>{};
    final out = <Track>[];
    for (final t in [...lib.recents.take(3), ...lib.liked.take(3)]) {
      if (t.audioUrl.startsWith('http') && ids.add(t.id)) out.add(t);
    }
    return out.take(4).toList();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_future == null) {
      final seeds = _seeds();
      if (seeds.isNotEmpty) _future = _load(seeds);
    }
  }

  Future<_Picks> _load(List<Track> seeds) async {
    final src = context.read<MusicSource>();
    final lib = context.read<LibraryService>();
    if (src is! JioSaavnSource) return const _Picks([], null, [], []);
    final lists = await Future.wait<List<Track>>(
      seeds.map<Future<List<Track>>>((s) async {
        try {
          return await src.suggestions(s.id);
        } catch (_) {
          return <Track>[];
        }
      }),
    );
    final known = <String>{
      ...lib.liked.map((t) => t.id),
      ...lib.recents.map((t) => t.id),
    };
    final score = <String, int>{};
    final byId = <String, Track>{};
    for (final l in lists) {
      for (final t in l) {
        if (known.contains(t.id)) continue;
        byId[t.id] = t;
        score[t.id] = (score[t.id] ?? 0) + 1;
      }
    }
    final mixed = byId.values.toList()
      ..sort((a, b) => (score[b.id] ?? 0).compareTo(score[a.id] ?? 0));

    final counts = <String, int>{};
    for (final t in [...lib.liked, ...lib.recents]) {
      final a = t.artist.split(',').first.trim();
      if (a.isEmpty || a == 'On this device') continue;
      counts[a] = (counts[a] ?? 0) + 1;
    }
    final top = counts.keys.toList()
      ..sort((a, b) => (counts[b] ?? 0).compareTo(counts[a] ?? 0));
    final refs = await Future.wait<CollectionRef?>(
      top.take(4).map<Future<CollectionRef?>>((n) async {
        try {
          final r = await src.artistRefs(n);
          return r.isEmpty ? null : r.first;
        } catch (_) {
          return null;
        }
      }),
    );
    return _Picks(
      mixed.take(24).toList(),
      seeds.first,
      lists.first.where((t) => !known.contains(t.id)).take(15).toList(),
      refs.whereType<CollectionRef>().toList(),
    );
  }

  void _refresh() {
    final seeds = _seeds();
    setState(() => _future = seeds.isEmpty ? null : _load(seeds));
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LibraryService>();
    final f = _future;
    if (f == null) {
      return FadeSlideIn(
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(colors: [
              kGreen.withAlpha(60),
              kSurface,
            ]),
            border: Border.all(color: kGreen.withAlpha(60)),
          ),
          child: const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: kGreen, size: 30),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Play or like a few songs and YUTA will build smart recommendations just for you.',
                  style: TextStyle(color: Colors.white70, height: 1.35),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return FutureBuilder<_Picks>(
      future: f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [SectionTitle('Made for you'), SkeletonShelf()],
          );
        }
        final d = snap.data;
        if (snap.hasError || d == null || d.mixed.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(child: SectionTitle('Made for you')),
                IconButton(
                  tooltip: 'Refresh',
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
                  onPressed: _refresh,
                ),
              ],
            ),
            ShelfList(d.mixed),
            if (d.artists.isNotEmpty) ...[
              const SectionTitle('Artists you may like'),
              RefShelf(items: d.artists, circle: true),
            ],
            if (d.seed != null && d.because.isNotEmpty) ...[
              SectionTitle('Because you listened to ${d.seed!.title}'),
              ShelfList(d.because),
            ],
          ],
        );
      },
    );
  }
}
