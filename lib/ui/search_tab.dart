import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/collection.dart';
import '../models/track.dart';
import '../services/jiosaavn_source.dart';
import '../services/music_source.dart';
import '../services/player_service.dart';
import '../services/settings_service.dart';
import 'animations.dart';
import 'collection_screen.dart';
import 'developer_screen.dart';
import 'device_songs_screen.dart';
import 'library_tab.dart';
import 'offline_screen.dart';
import 'settings_screen.dart';
import 'widgets.dart';

class _Results {
  final List<Track> tracks;
  final List<CollectionRef> artists;
  final List<CollectionRef> albums;
  const _Results(this.tracks, this.artists, this.albums);
}

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final _controller = TextEditingController();
  Future<_Results>? _future;
  String _label = '';
  String? _tag;

  static const _genres = <(String, String, Color)>[
    ('Pop', 'pop', Color(0xFFE13300)),
    ('Rock', 'rock', Color(0xFF8D67AB)),
    ('Electronic', 'electronic', Color(0xFF1E3264)),
    ('Hip hop', 'hiphop', Color(0xFFBC5900)),
    ('Jazz', 'jazz', Color(0xFF477D95)),
    ('Chill', 'lounge', Color(0xFF148A08)),
    ('Classical', 'classical', Color(0xFF7D4B32)),
    ('Ambient', 'ambient', Color(0xFF503750)),
  ];

  Future<_Results> _fetch(String q, String? tag) async {
    final src = context.read<MusicSource>();
    if (tag != null) return _Results(await src.byTag(tag), const [], const []);
    final tracks = await src.search(q);
    var artists = <CollectionRef>[];
    var albums = <CollectionRef>[];
    if (src is JioSaavnSource) {
      try {
        artists = await src.artistRefs(q);
      } catch (_) {}
      try {
        albums = await src.albumRefs(q);
      } catch (_) {}
    }
    return _Results(tracks, artists, albums);
  }

  void _run(String q, {String? tag}) {
    final t = q.trim();
    if (t.isEmpty) return;
    setState(() {
      _label = t;
      _tag = tag;
      _future = _fetch(t, tag);
    });
  }

  void _clear() {
    _controller.clear();
    setState(() => _future = null);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom + 16;
    final settings = context.watch<SettingsService>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
          child: Row(
            children: [
              const Expanded(
                  child: Text('Search',
                      style:
                          TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
              PopupMenuButton<String>(
                tooltip: 'Audio quality',
                initialValue: settings.quality,
                onSelected: (value) {
                  settings.setQuality(value);
                  final source = context.read<MusicSource>();
                  if (source is JioSaavnSource) source.setQuality(value);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: '320kbps', child: Text('320 kbps \u2022 Best')),
                  PopupMenuItem(value: '160kbps', child: Text('160 kbps')),
                  PopupMenuItem(value: '96kbps', child: Text('96 kbps')),
                  PopupMenuItem(
                      value: '48kbps', child: Text('48 kbps \u2022 Data saver')),
                ],
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.graphic_eq, size: 16),
                    const SizedBox(width: 6),
                    Text(settings.quality, style: const TextStyle(fontSize: 12)),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ]),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: _run,
            decoration: InputDecoration(
              hintText: 'Songs, artists or albums',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _future == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close), onPressed: _clear),
              filled: true,
              fillColor: Colors.white12,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        if (_future == null) const _QuickActions(),
        Expanded(
          child: _future == null
              ? ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 8, 16, bottom),
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text('Browse all',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                    GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 92,
                      ),
                      children: [
                        for (var i = 0; i < _genres.length; i++)
                          FadeSlideIn(
                            delay: Duration(milliseconds: 40 * i),
                            dy: 12,
                            child: PressScale(
                              onTap: () {
                                final g = _genres[i];
                                _controller.text = g.$1;
                                _run(g.$1, tag: g.$2);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _genres[i].$3,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.topLeft,
                                child: Text(_genres[i].$1,
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                )
              : FutureBuilder<_Results>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return ErrorRetry(
                        message: snap.error
                            .toString()
                            .replaceFirst('Exception: ', ''),
                        onRetry: () => _run(_label, tag: _tag),
                      );
                    }
                    final r = snap.data!;
                    if (r.tracks.isEmpty &&
                        r.artists.isEmpty &&
                        r.albums.isEmpty) {
                      return Center(child: Text('No results for "$_label"'));
                    }
                    return ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(bottom: bottom),
                      children: [
                        if (r.artists.isNotEmpty) ...[
                          const SectionTitle('Artists'),
                          RefShelf(items: r.artists, circle: true),
                        ],
                        if (r.albums.isNotEmpty) ...[
                          const SectionTitle('Albums'),
                          RefShelf(items: r.albums),
                        ],
                        if (r.tracks.isNotEmpty) ...[
                          const SectionTitle('Songs'),
                          for (var i = 0; i < r.tracks.length; i++)
                            TrackTile(
                              track: r.tracks[i],
                              onTap: () => context
                                  .read<PlayerService>()
                                  .playQueue(r.tracks, i),
                            ),
                        ],
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _QuickItem {
  final IconData? icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickItem(this.icon, this.label, this.color, this.onTap);
}

/// Row of quick-access icons shown under the search bar.
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    void go(Widget page) {
      HapticFeedback.selectionClick();
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => page));
    }

    final items = <_QuickItem>[
      _QuickItem(Icons.offline_pin_rounded, 'Offline',
          const Color(0xFF1DB954), () => go(const OfflineScreen())),
      _QuickItem(Icons.phone_android_rounded, 'Phone',
          const Color(0xFF4DA3FF), () => go(const DeviceSongsScreen())),
      _QuickItem(Icons.download_done_rounded, 'Downloads',
          const Color(0xFFFFB84D), () => go(const OfflineDownloadsScreen())),
      _QuickItem(Icons.favorite_rounded, 'Liked', const Color(0xFFFF5C8A),
          () => go(const TrackListScreen(title: 'Liked Songs'))),
      _QuickItem(Icons.settings_rounded, 'Settings',
          const Color(0xFFB0B0B8), () => go(const SettingsScreen())),
      _QuickItem(Icons.person_rounded, 'Developer',
          const Color(0xFFB07CFF), () => go(const DeveloperScreen())),
      _QuickItem(null, 'Telegram', const Color(0xFF229ED9),
          () => openTelegram(context)),
    ];
    return SizedBox(
      height: 94,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) {
          final it = items[i];
          return FadeSlideIn(
            delay: Duration(milliseconds: 60 * i),
            dy: 12,
            child: PressScale(
              onTap: it.onTap,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          it.color.withAlpha(70),
                          it.color.withAlpha(22),
                        ],
                      ),
                      border: Border.all(color: it.color.withAlpha(90)),
                    ),
                    child: it.icon == null
                        ? const Center(child: TelegramLogo(size: 30))
                        : Icon(it.icon, color: it.color, size: 27),
                  ),
                  const SizedBox(height: 6),
                  Text(it.label,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.white70)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
