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
  String _query = '';

  void _run(String q) {
    final t = q.trim();
    if (t.isEmpty) return;
    setState(() {
      _query = t;
      _future = context.read<MusicSource>().search(t);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: _run,
            decoration: InputDecoration(
              hintText: 'Songs, artists, albums',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white12,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: _future == null
              ? const Center(
                  child: Text('Search for something to play',
                      style: TextStyle(color: Colors.white54)))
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
                        onRetry: () => _run(_query),
                      );
                    }
                    final tracks = snap.data!;
                    if (tracks.isEmpty) {
                      return Center(child: Text('No results for "$_query"'));
                    }
                    return ListView.builder(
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
