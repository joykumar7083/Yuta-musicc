import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/track.dart';
import 'music_source.dart';

/// Client for the user's YUTA Music JioSaavn API deployment.
class JioSaavnSource implements MusicSource {
  static const String baseUrl = 'https://yuta-music-api.vercel.app';
  final http.Client _client;
  String preferredQuality = '320kbps';
  void setQuality(String quality) { preferredQuality = quality; }

  JioSaavnSource({http.Client? client}) : _client = client ?? http.Client();

  String _cleanUrl(String value) => value
      .replaceAll('\u0004', '')
      .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
      .trim();

  Future<dynamic> _get(String path, [Map<String, String>? params]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: params);
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 25));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Music server error (${response.statusCode}). Try again.');
    }
    try {
      final body = jsonDecode(response.body);
      if (body is Map) {
        final success = body['success'];
        if (success == false) {
          throw Exception((body['message'] ?? body['error'] ?? 'Request failed').toString());
        }
      }
      return body;
    } on FormatException {
      throw Exception('Music server returned invalid data.');
    }
  }

  dynamic _unwrap(dynamic value) {
    var current = value;
    for (var i = 0; i < 5; i++) {
      if (current is Map) {
        if (current['data'] != null) {
          current = current['data'];
        } else if (current['results'] != null) {
          current = current['results'];
        } else if (current['result'] != null) {
          current = current['result'];
        } else {
          break;
        }
      } else {
        break;
      }
    }
    return current;
  }

  List<Map<String, dynamic>> _items(dynamic value) {
    final data = _unwrap(value);
    if (data is List) {
      return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (data is Map) {
      for (final key in ['results', 'songs', 'tracks', 'items', 'data']) {
        final nested = data[key];
        if (nested is List) {
          return nested.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        }
        if (nested is Map) {
          final found = _items(nested);
          if (found.isNotEmpty) return found;
        }
      }
      if (data.containsKey('id') || data.containsKey('songId')) {
        return [Map<String, dynamic>.from(data)];
      }
    }
    return [];
  }

  String _text(dynamic value) {
    if (value == null) return '';
    if (value is String || value is num) return value.toString();
    if (value is Map) {
      return _text(value['name'] ?? value['title'] ?? value['label'] ?? value['id']);
    }
    if (value is List) {
      return value.map(_text).where((s) => s.isNotEmpty).join(', ');
    }
    return '';
  }

  String _url(dynamic value, {bool audio = false}) {
    if (value is String) {
      final cleaned = _cleanUrl(value);
      return cleaned.startsWith('https://') || cleaned.startsWith('http://')
          ? cleaned : '';
    }
    if (value is List) {
      final entries = value.whereType<Map>().toList();
      if (entries.isEmpty) {
        for (final item in value) {
          final found = _url(item, audio: audio);
          if (found.isNotEmpty) return found;
        }
        return '';
      }
      entries.sort((a, b) => _quality(b).compareTo(_quality(a)));
      for (final entry in entries) {
        final found = _url(entry, audio: audio);
        if (found.isNotEmpty) return found;
      }
      return '';
    }
    if (value is Map) {
      final keys = audio
          ? ['url', 'link', 'src', 'audioUrl', 'media_url']
          : ['url', 'link', 'src'];
      for (final key in keys) {
        final candidate = value[key];
        if (candidate is String) {
          final cleaned = _cleanUrl(candidate);
          if (cleaned.startsWith('https://') || cleaned.startsWith('http://')) return cleaned;
        }
      }
    }
    return '';
  }

  int _quality(Map entry) {
    final raw = _text(entry['quality'] ?? entry['bitrate'] ?? entry['label']);
    final match = RegExp(r'\d+').firstMatch(raw);
    return match == null ? 0 : int.tryParse(match.group(0)!) ?? 0;
  }

  String _audio(Map<String, dynamic> j) {
    for (final key in ['downloadUrl', 'download_url', 'audioUrl', 'audio_url',
      'media_url', 'mediaUrl', 'streamUrl', 'stream_url', 'audio']) {
      final value = j[key];
      if (value is List) {
        for (final entry in value.whereType<Map>()) {
          final quality = _text(entry['quality'] ?? entry['bitrate'] ?? entry['label'])
              .toLowerCase().replaceAll(' ', '');
          if (quality == preferredQuality.toLowerCase()) {
            final selected = _url(entry, audio: true);
            if (selected.isNotEmpty) return selected;
          }
        }
      }
      final found = _url(value, audio: true);
      if (found.isNotEmpty) return found;
    }
    return '';
  }

  String _image(Map<String, dynamic> j) {
    for (final key in ['image', 'images', 'imageUrl', 'image_url', 'thumbnail', 'cover']) {
      final found = _url(j[key]);
      if (found.isNotEmpty) return found;
    }
    final album = j['album'];
    if (album is Map) return _image(Map<String, dynamic>.from(album));
    return '';
  }

  String _artist(Map<String, dynamic> j) {
    return _text(j['primaryArtists'] ?? j['artist'] ?? j['artists'] ??
        j['singers'] ?? j['artist_name']);
  }

  Track _track(Map<String, dynamic> j) {
    final album = j['album'];
    return Track(
      id: _text(j['id'] ?? j['songId'] ?? j['song_id']),
      title: _text(j['name'] ?? j['title'] ?? j['song']),
      artist: _artist(j),
      album: album is Map
          ? _text(album['name'] ?? album['title'])
          : _text(album ?? j['albumName']),
      imageUrl: _image(j),
      audioUrl: _audio(j),
      duration: int.tryParse(_text(j['duration'] ?? j['durationInSec'])) ?? 0,
    );
  }

  Future<List<Track>> _search(String endpoint, String query) async {
    final response = await _get(endpoint, {'query': query, 'page': '0', 'limit': '30'});
    return _items(response)
        .map(_track)
        .where((track) => track.id.isNotEmpty)
        .toList();
  }

  @override
  Future<List<Track>> search(String query) => searchSongs(query);

  Future<Map<String, dynamic>> searchAll(String query) async {
    final result = _unwrap(await _get('/api/search', {'query': query, 'page': '0', 'limit': '20'}));
    return result is Map ? Map<String, dynamic>.from(result) : {'results': result};
  }

  Future<List<Track>> searchSongs(String query) =>
      _search('/api/search/songs', query);

  Future<List<Map<String, dynamic>>> searchAlbums(String query) async =>
      _items(await _get('/api/search/albums', {'query': query, 'page': '0', 'limit': '20'}));

  Future<List<Map<String, dynamic>>> searchArtists(String query) async =>
      _items(await _get('/api/search/artists', {'query': query, 'page': '0', 'limit': '20'}));

  Future<List<Map<String, dynamic>>> searchPlaylists(String query) async =>
      _items(await _get('/api/search/playlists', {'query': query, 'page': '0', 'limit': '20'}));

  Future<Map<String, dynamic>> album({String? id, String? link}) async =>
      Map<String, dynamic>.from(_unwrap(await _get('/api/albums',
          id != null ? {'id': id} : {'link': link ?? ''})));

  Future<Map<String, dynamic>> artist({String? id, String? link}) async =>
      Map<String, dynamic>.from(_unwrap(await _get('/api/artists',
          id != null ? {'id': id} : {'link': link ?? ''})));

  Future<Map<String, dynamic>> playlist({String? id, String? link}) async =>
      Map<String, dynamic>.from(_unwrap(await _get('/api/playlists',
          id != null ? {'id': id} : {'link': link ?? ''})));

  Future<List<Track>> songById(String id) async =>
      _items(await _get('/api/songs/$id')).map(_track).where((t) => t.audioUrl.isNotEmpty).toList();

  Future<List<Track>> songs({String? ids, String? link}) async =>
      _items(await _get('/api/songs', ids != null ? {'ids': ids} : {'link': link ?? ''}))
          .map(_track).where((t) => t.audioUrl.isNotEmpty).toList();

  Future<List<Track>> suggestions(String id) async =>
      _items(await _get('/api/songs/$id/suggestions'))
          .map(_track).where((t) => t.audioUrl.isNotEmpty).toList();

  void close() => _client.close();

  @override
  Future<List<Track>> trending() => searchSongs('trending');

  @override
  Future<List<Track>> byTag(String tag) => searchSongs(tag);
}
