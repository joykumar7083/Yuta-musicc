import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/track.dart';

class LibraryService extends ChangeNotifier {
  List<Track> liked = [];
  Map<String, List<Track>> playlists = {};

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final l = p.getString('liked');
      if (l != null) {
        liked = (jsonDecode(l) as List)
            .map((e) => Track.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      final pl = p.getString('playlists');
      if (pl != null) {
        final m = jsonDecode(pl) as Map<String, dynamic>;
        playlists = m.map((k, v) => MapEntry(
            k,
            (v as List)
                .map((e) => Track.fromJson(e as Map<String, dynamic>))
                .toList()));
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('liked', jsonEncode(liked.map((t) => t.toJson()).toList()));
    await p.setString(
        'playlists',
        jsonEncode(playlists.map(
            (k, v) => MapEntry(k, v.map((t) => t.toJson()).toList()))));
  }

  bool isLiked(Track t) => liked.any((x) => x.id == t.id);

  /// Returns true if now liked.
  bool toggleLike(Track t) {
    final was = isLiked(t);
    if (was) {
      liked.removeWhere((x) => x.id == t.id);
    } else {
      liked.insert(0, t);
    }
    _save();
    notifyListeners();
    return !was;
  }

  bool createPlaylist(String name) {
    final n = name.trim();
    if (n.isEmpty || playlists.containsKey(n)) return false;
    playlists[n] = [];
    _save();
    notifyListeners();
    return true;
  }

  void deletePlaylist(String name) {
    playlists.remove(name);
    _save();
    notifyListeners();
  }

  /// Returns false if the track was already in the playlist.
  bool addToPlaylist(String name, Track t) {
    final list = playlists[name];
    if (list == null || list.any((x) => x.id == t.id)) return false;
    list.add(t);
    _save();
    notifyListeners();
    return true;
  }

  void removeFromPlaylist(String name, Track t) {
    playlists[name]?.removeWhere((x) => x.id == t.id);
    _save();
    notifyListeners();
  }
}
