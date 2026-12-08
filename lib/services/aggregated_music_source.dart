import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/track.dart';
import 'jiosaavn_source.dart';
import 'music_source.dart';

/// Searches the licensed/open provider aggregation API.
/// Audio is streamed directly from the provider via a short redirect.
class AggregatedMusicSource implements MusicSource {
  final http.Client _client;
  final Duration timeout;

  AggregatedMusicSource({http.Client? client, this.timeout = const Duration(seconds: 15)})
      : _client = client ?? http.Client();

  Uri _endpoint(String path, Map<String, String> query) =>
      Uri.parse(JioSaavnSource.baseUrl).resolve(path).replace(queryParameters: query);

  Future<List<Track>> _search(String query) async {
    final uri = _endpoint('/api/v2/search', {'q': query, 'limit': '20', 'source': 'all'});
    final response = await _client.get(uri, headers: const {'Accept': 'application/json'}).timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Music search failed (${response.statusCode}).');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['success'] != true) {
      throw Exception(decoded is Map ? (decoded['error'] ?? 'Music search failed').toString() : 'Invalid music API response.');
    }
    final raw = decoded['results'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((item) {
      final value = Map<String, dynamic>.from(item);
      final source = (value['source'] ?? '').toString();
      final sourceId = (value['sourceId'] ?? '').toString();
      final audio = (value['audioUrl'] ?? '').toString();
      final download = (value['downloadUrl'] ?? '').toString();
      final base = Uri.parse(JioSaavnSource.baseUrl);
      final audioUri = audio.isEmpty ? '' : base.resolve(audio).toString();
      final downloadUri = download.isEmpty ? '' : base.resolve(download).toString();
      return Track(
        id: (value['id'] ?? '$source:$sourceId').toString(),
        title: (value['title'] ?? '').toString(),
        artist: (value['artist'] ?? '').toString(),
        album: (value['album'] ?? '').toString(),
        imageUrl: (value['imageUrl'] ?? '').toString(),
        audioUrl: audioUri,
        duration: value['duration'] is num ? (value['duration'] as num).toInt() : int.tryParse((value['duration'] ?? '0').toString()) ?? 0,
        source: source,
        downloadable: value['downloadable'] == true && downloadUri.isNotEmpty,
        downloadUrl: downloadUri,
      );
    }).where((track) => track.id.isNotEmpty && track.title.isNotEmpty && track.audioUrl.isNotEmpty).toList();
  }

  @override
  Future<List<Track>> search(String query) {
    final value = query.trim();
    if (value.isEmpty) return Future.value(const []);
    return _search(value);
  }

  @override
  Future<List<Track>> trending() => _search('trending');

  @override
  Future<List<Track>> byTag(String tag) {
    final value = tag.trim();
    if (value.isEmpty) return Future.value(const []);
    return _search(value);
  }

  void close() => _client.close();
}
