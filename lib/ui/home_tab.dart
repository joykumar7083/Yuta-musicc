import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/music_source.dart';
import '../services/player_service.dart';
import 'widgets.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late Future<List<Track>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<MusicSource>().trending();
  }

  void _reload() =>
      setState(() => _future = context.read<MusicSource>().trending());

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text('Trending this week',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        ),
        Expanded(
          child: FutureBuilder<List<Track>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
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
