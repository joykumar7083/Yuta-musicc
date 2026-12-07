import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/track.dart';
import 'music_source.dart';

/// Jamendo: free, Creative Commons licensed music.
/// Get a client id at https://devportal.jamendo.com
class JamendoSource implements MusicSource {
  static const clientId =
      String.fromEnvironment('JAMENDO_CLIENT_ID', defaultValue: '');

  Future<List<Track>> _get(Map<String, String> extra) async {
    if (clientId.isEmpty) {
      throw Exception('Jamendo client ID is missing. Add JAMENDO_CLIENT_ID.');
    }
    final uri = Uri.https('api.jamendo.com', '/v3.0/tracks/', {
      'client_id': clientId,
      'format': 'json',
      'limit': '30',
      'audioformat': 'mp32',
      'imagesize': '300',
      ...extra,
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw Exception('Server error (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final headers = data['headers'] as Map<String, dynamic>?;
    if (headers != null && headers['status'] == 'failed') {
      throw Exception((headers['error_message'] ?? 'Request failed').toString());
    }
    final results = (data['results'] as List? ?? []);
    return results
        .map((e) => e as Map<String, dynamic>)
        .map((j) => Track(
              id: j['id'].toString(),
              title: (j['name'] ?? '') as String,
              artist: (j['artist_name'] ?? '') as String,
              album: (j['album_name'] ?? '') as String,
              imageUrl: (j['image'] ?? j['album_image'] ?? '') as String,
              audioUrl: (j['audio'] ?? '') as String,
              duration: ((j['duration'] ?? 0) as num).toInt(),
            ))
        .where((t) => t.audioUrl.isNotEmpty)
        .toList();
  }

  @override
  Future<List<Track>> trending() => _get({'order': 'popularity_week'});

  @override
  Future<List<Track>> search(String query) =>
      _get({'search': query, 'order': 'relevance'});

  @override
  Future<List<Track>> byTag(String tag) =>
      _get({'tags': tag, 'order': 'popularity_week'});
}
