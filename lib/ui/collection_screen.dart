import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/collection.dart';
import '../services/jiosaavn_source.dart';
import '../services/music_source.dart';
import '../services/player_service.dart';
import 'animations.dart';
import 'dialogs.dart';
import 'theme.dart';
import 'widgets.dart';

void openCollection(BuildContext context, CollectionRef ref,
    {required bool artist}) {
  Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CollectionScreen(ref: ref, artist: artist)));
}

/// Opens the artist page for a name such as "Arijit Singh, Pritam".
Future<void> openArtistByName(BuildContext context, String name) async {
  final src = context.read<MusicSource>();
  if (src is! JioSaavnSource) return;
  final first = name.split(RegExp(r'[,&]')).first.trim();
  if (first.isEmpty) return;
  try {
    final found = await src.artistRefs(first);
    if (!context.mounted) return;
    if (found.isEmpty) {
      showMessage(context, 'Artist not found', 'No artist page found for $first.');
      return;
    }
    openCollection(context, found.first, artist: true);
  } catch (_) {
    if (context.mounted) {
      showMessage(context, 'Could not open artist',
          'Check your internet connection and try again.');
    }
  }
}

/// Horizontal shelf of albums or (round) artists.
class RefShelf extends StatelessWidget {
  final List<CollectionRef> items;
  final bool circle;
  const RefShelf({super.key, required this.items, this.circle = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: circle ? 180 : 206,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final r = items[i];
          return FadeSlideIn(
            delay: Duration(milliseconds: 50 * (i > 6 ? 6 : i)),
            dy: 12,
            child: PressScale(
              onTap: () => openCollection(context, r, artist: circle),
              child: SizedBox(
                width: 140,
                child: Column(
                  crossAxisAlignment:
                      circle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                  children: [
                    Art(r.imageUrl, size: 140, radius: circle ? 70 : 10),
                    const SizedBox(height: 8),
                    Text(r.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: circle ? TextAlign.center : TextAlign.start,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    if (!circle && r.subtitle.isNotEmpty)
                      Text(r.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white60)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shelf that loads its items; hides itself when empty or on error.
class RefShelfLoader extends StatefulWidget {
  final String title;
  final bool circle;
  final Future<List<CollectionRef>> Function() loader;
  const RefShelfLoader({
    super.key,
    required this.title,
    required this.loader,
    this.circle = false,
  });

  @override
  State<RefShelfLoader> createState() => _RefShelfLoaderState();
}

class _RefShelfLoaderState extends State<RefShelfLoader> {
  late final Future<List<CollectionRef>> _f = widget.loader();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CollectionRef>>(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [SectionTitle(widget.title), const SkeletonShelf()],
          );
        }
        final data = snap.data;
        if (snap.hasError || data == null || data.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(widget.title),
            RefShelf(items: data, circle: widget.circle),
          ],
        );
      },
    );
  }
}

/// Spotify-style artist / album page.
class CollectionScreen extends StatefulWidget {
  final CollectionRef ref;
  final bool artist;
  const CollectionScreen({super.key, required this.ref, required this.artist});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  late Future<CollectionPage> _future = _load();

  Future<CollectionPage> _load() {
    final src = context.read<MusicSource>();
    if (src is! JioSaavnSource) {
      return Future<CollectionPage>.error(Exception('Not available'));
    }
    return widget.artist
        ? src.artistPage(widget.ref.id)
        : src.albumPage(widget.ref.id);
  }

  void _retry() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: FutureBuilder<CollectionPage>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return _header(context, null);
          }
          if (snap.hasError || snap.data == null) {
            return ErrorRetry(
              message: 'Could not load this page. Check your internet connection.',
              onRetry: _retry,
            );
          }
          return _content(context, snap.data!);
        },
      ),
    );
  }

  Widget _header(BuildContext context, CollectionPage? page) {
    final title = page?.title.isNotEmpty == true ? page!.title : widget.ref.title;
    final sub = page?.subtitle.isNotEmpty == true ? page!.subtitle : widget.ref.subtitle;
    final image = page?.imageUrl.isNotEmpty == true ? page!.imageUrl : widget.ref.imageUrl;
    final top = MediaQuery.of(context).padding.top + kToolbarHeight;
    final base = colorFor(title, light: 0.30);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, top + 4, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [base, kBg],
        ),
      ),
      child: Column(
        children: [
          FadeSlideIn(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.artist ? 100 : 14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withAlpha(120),
                      blurRadius: 30,
                      offset: const Offset(0, 14)),
                ],
              ),
              child: Art(image,
                  size: 200, radius: widget.artist ? 100 : 14),
            ),
          ),
          const SizedBox(height: 18),
          FadeSlideIn(
            delay: const Duration(milliseconds: 100),
            child: Text(title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800)),
          ),
          if (sub.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 160),
                child: Text(sub,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60)),
              ),
            ),
          if (page != null && page.tracks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 220),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final p = context.read<PlayerService>();
                        await p.playQueue(page.tracks, 0);
                        if (!p.shuffle) await p.toggleShuffle();
                      },
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Shuffle'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: () =>
                          context.read<PlayerService>().playQueue(page.tracks, 0),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Play'),
                    ),
                  ],
                ),
              ),
            ),
          if (page == null)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, CollectionPage page) {
    final bottom = MediaQuery.of(context).padding.bottom + 90;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: bottom),
      children: [
        _header(context, page),
        if (page.tracks.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text('No playable songs found here.',
                  style: TextStyle(color: Colors.white54)),
            ),
          )
        else ...[
          SectionTitle(widget.artist ? 'Popular songs' : 'Songs'),
          for (var i = 0; i < page.tracks.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 35 * (i > 10 ? 10 : i)),
              dy: 10,
              child: TrackTile(
                track: page.tracks[i],
                onTap: () =>
                    context.read<PlayerService>().playQueue(page.tracks, i),
              ),
            ),
        ],
        if (page.albums.isNotEmpty) ...[
          const SectionTitle('Albums'),
          RefShelf(items: page.albums),
        ],
        if (page.similar.isNotEmpty) ...[
          const SectionTitle('Fans also like'),
          RefShelf(items: page.similar, circle: true),
        ],
      ],
    );
  }
}
