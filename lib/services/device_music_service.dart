import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/track.dart';

/// Finds every audio file on the phone after the user allows storage access.
class DeviceMusicService extends ChangeNotifier {
  List<Track> songs = [];
  bool scanning = false;
  bool granted = false;
  bool asked = false;
  DateTime? lastScan;

  static const _exts = <String>{
    '.mp3', '.m4a', '.aac', '.wav', '.flac', '.ogg', '.opus', '.wma', '.amr',
  };
  static const _skipDirs = <String>{'android', 'cache', 'thumbnails', '.thumbnails'};
  static const _skipPaths = <String>[
    '/ringtones/', '/notifications/', '/alarms/', '/voice notes/', '/voice_notes/',
    '/whatsapp/media/whatsapp voice', '/call recordings/',
  ];

  bool get _supported => !kIsWeb && Platform.isAndroid;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      asked = p.getBool('device_perm_asked') ?? false;
      final raw = p.getString('device_songs');
      if (raw != null && raw.isNotEmpty) {
        final v = jsonDecode(raw);
        if (v is List) {
          songs = v
              .whereType<Map>()
              .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
              .where((t) => File(t.audioUrl).existsSync())
              .toList();
        }
      }
      granted = await _hasPermission();
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> _hasPermission() async {
    if (!_supported) return false;
    try {
      final audio = await Permission.audio.status;
      final storage = await Permission.storage.status;
      final manage = await Permission.manageExternalStorage.status;
      return audio.isGranted || storage.isGranted || manage.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<void> markAsked() async {
    asked = true;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('device_perm_asked', true);
    } catch (_) {}
    notifyListeners();
  }

  /// Asks for music / storage permission, then scans the phone.
  Future<bool> requestAccess() async {
    if (!_supported) return false;
    try {
      final result = await [Permission.audio, Permission.storage].request();
      granted = result.values.any((s) => s.isGranted) || await _hasPermission();
    } catch (_) {
      granted = false;
    }
    await markAsked();
    if (granted) await scan();
    return granted;
  }

  /// "All files access" - finds songs in every folder.
  Future<bool> requestFullAccess() async {
    if (!_supported) return false;
    try {
      final status = await Permission.manageExternalStorage.request();
      granted = status.isGranted || await _hasPermission();
    } catch (_) {}
    notifyListeners();
    if (granted) await scan();
    return granted;
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }

  Future<void> scan() async {
    if (scanning || !_supported) return;
    scanning = true;
    notifyListeners();
    final found = <Track>[];
    try {
      final roots = <String>['/storage/emulated/0'];
      try {
        await for (final e in Directory('/storage').list().handleError((Object _) {})) {
          if (e is Directory) {
            final name = e.path.split('/').last;
            if (name != 'emulated' && name != 'self') roots.add(e.path);
          }
        }
      } catch (_) {}
      final seen = <String>{};
      for (final root in roots) {
        await _walk(Directory(root), found, seen, 0);
      }
    } catch (_) {}
    found.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    songs = found;
    scanning = false;
    lastScan = DateTime.now();
    notifyListeners();
    await _save();
  }

  int _counter = 0;

  Future<void> _walk(Directory dir, List<Track> out, Set<String> seen, int depth) async {
    if (depth > 8) return;
    try {
      await for (final e in dir.list(followLinks: false).handleError((Object _) {})) {
        final path = e.path;
        final name = path.split('/').last;
        if (e is Directory) {
          final lower = name.toLowerCase();
          if (name.startsWith('.') || _skipDirs.contains(lower)) continue;
          await _walk(e, out, seen, depth + 1);
        } else if (e is File) {
          final dot = name.lastIndexOf('.');
          if (dot < 0) continue;
          final ext = name.substring(dot).toLowerCase();
          if (!_exts.contains(ext)) continue;
          final lowerPath = path.toLowerCase();
          if (_skipPaths.any(lowerPath.contains)) continue;
          if (!seen.add(path)) continue;
          int size = 0;
          try {
            size = await e.length();
          } catch (_) {}
          if (size < 150 * 1024) continue;
          out.add(_trackFor(path, name.substring(0, dot)));
          _counter++;
          if (_counter % 60 == 0) {
            await Future<void>.delayed(Duration.zero);
          }
        }
      }
    } catch (_) {}
  }

  Track _trackFor(String path, String baseName) {
    var title = baseName.replaceAll('_', ' ').trim();
    var artist = 'On this device';
    final split = title.split(' - ');
    if (split.length >= 2 && split.first.trim().isNotEmpty) {
      artist = split.first.trim();
      title = split.sublist(1).join(' - ').trim();
    }
    return Track(
      id: 'device_${path.hashCode}',
      title: title.isEmpty ? baseName : title,
      artist: artist,
      album: 'Phone storage',
      imageUrl: '',
      audioUrl: path,
      duration: 0,
    );
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('device_songs', jsonEncode(songs.map((t) => t.toJson()).toList()));
    } catch (_) {}
  }
}
