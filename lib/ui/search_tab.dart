import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/music_source.dart';
import '../services/player_service.dart';
import 'widgets.dart';

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final _controller = TextEditingController();
  Future<List<Track>>? _future;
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

  void _run(String q, {String? tag}) {
    final t = q.trim();
    if (t.isEmpty) return;
    final src = context.read<MusicSource>();
    setState(() {
      _label = t;
      _tag = tag;
      _future = tag != null ? src.byTag(tag) : src.search(t);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text('Search',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: _run,
            decoration: InputDecoration(
              hintText: 'What do you want to listen to?',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _future == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close), onPressed: _clear),
              filled: true,
              fillColor: Colors.white12,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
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
                        for (final g in _genres)
                          GestureDetector(
                            onTap: () {
                              _controller.text = g.$1;
                              _run(g.$1, tag: g.$2);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: g.$3,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.topLeft,
                              child: Text(g.$1,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                            ),
                          ),
                      ],
                    ),
                  ],
                )
              : FutureBuilder<List<Track>>(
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
                    final tracks = snap.data!;
                    if (tracks.isEmpty) {
                      return Center(child: Text('No results for \"$_label\"'));
                    }
                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.only(bottom: bottom),
                      itemCount: tracks.length,
                      itemBuilder: (_, i) => TrackTile(
                        track: tracks[i],
                        onTap: () =>
                            context.read<PlayerService>().playQueue(tracks, i),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
