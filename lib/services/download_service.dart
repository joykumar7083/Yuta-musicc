import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/track.dart';

enum DownloadState { downloading, completed, failed, cancelled }

class DownloadTask {
  DownloadTask(this.track);
  final Track track;
  DownloadState state = DownloadState.downloading;
  int received = 0;
  int total = 0;
  int secondsRemaining = 0;
  String? error;
  double get progress => total > 0 ? (received / total).clamp(0.0, 1.0).toDouble() : 0.0;
  String get receivedLabel => _size(received);
  String get totalLabel => total > 0 ? _size(total) : 'Calculating…';
  String get etaLabel {
    if (state == DownloadState.completed) return 'Completed';
    if (state == DownloadState.failed) return 'Failed';
    if (state == DownloadState.cancelled) return 'Cancelled';
    if (secondsRemaining <= 0) return 'Calculating time…';
    final d = Duration(seconds: secondsRemaining);
    if (d.inMinutes > 0) return '${d.inMinutes}m ${d.inSeconds % 60}s left';
    return '${d.inSeconds}s left';
  }
  static String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).toStringAsFixed(0)} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class DownloadService extends ChangeNotifier {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 25),
    receiveTimeout: const Duration(minutes: 10),
    followRedirects: true,
    maxRedirects: 8,
  ));
  final Map<String, DownloadTask> tasks = {};
  final Map<String, CancelToken> _tokens = {};
  List<Track> downloaded = [];
  List<Track> localSongs = [];
  bool ready = false;

  Future<Directory> get _folder async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory('${root.path}/YUTA Music/Downloads');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      downloaded = _decode(prefs.getString('offline_downloads'));
      localSongs = _decode(prefs.getString('local_audio_library'));
      downloaded = downloaded.where((t) => File(t.audioUrl).existsSync()).toList();
      localSongs = localSongs.where((t) => File(t.audioUrl).existsSync()).toList();
      await _save();
    } catch (_) {}
    ready = true;
    notifyListeners();
  }

  List<Track> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final value = jsonDecode(raw);
      if (value is! List) return [];
      return value.whereType<Map>().map((e) =>
        Track.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('offline_downloads',
      jsonEncode(downloaded.map((t) => t.toJson()).toList()));
    await prefs.setString('local_audio_library',
      jsonEncode(localSongs.map((t) => t.toJson()).toList()));
  }

  bool isDownloaded(Track track) =>
      downloaded.any((t) => t.id == track.id && File(t.audioUrl).existsSync());

  Future<void> download(Track track) async {
    if (isDownloaded(track) || _tokens.containsKey(track.id)) return;
    if (!track.downloadable) {
      final task = DownloadTask(track)
        ..state = DownloadState.failed
        ..error = 'এই গানটির Provider Download অনুমতি দেয়নি।';
      tasks[track.id] = task;
      notifyListeners();
      return;
    }
    final raw = (track.downloadUrl.isNotEmpty ? track.downloadUrl : track.audioUrl)
        .replaceAll('\u0004', '')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .trim();
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      final task = DownloadTask(track)
        ..state = DownloadState.failed
        ..error = 'Valid authorized download URL পাওয়া যায়নি।';
      tasks[track.id] = task;
      notifyListeners();
      return;
    }
    final task = DownloadTask(track);
    tasks[track.id] = task;
    final token = CancelToken();
    _tokens[track.id] = token;
    notifyListeners();
    final watch = Stopwatch()..start();
    try {
      final dir = await _folder;
      final safeId = track.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${dir.path}/$safeId.audio');
      await _dio.download(
        raw,
        file.path,
        cancelToken: token,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          task.received = received;
          task.total = total;
          final seconds = watch.elapsed.inSeconds;
          if (total > 0 && received > 0 && seconds > 0) {
            final speed = received / seconds;
            task.secondsRemaining = ((total - received) / speed).ceil();
          }
          notifyListeners();
        },
      );
      if (!await file.exists() || await file.length() == 0) {
        throw Exception('Audio file empty; server stream failed.');
      }
      final offline = track.copyWith(audioUrl: file.path);
      downloaded.removeWhere((t) => t.id == track.id);
      downloaded.insert(0, offline);
      task.state = DownloadState.completed;
      task.received = await file.length();
      task.total = task.received;
      await _save();
    } on DioException catch (e) {
      task.state = CancelToken.isCancel(e)
          ? DownloadState.cancelled : DownloadState.failed;
      task.error = CancelToken.isCancel(e)
          ? 'Download cancelled' : (e.message ?? 'Network error');
    } catch (e) {
      task.state = DownloadState.failed;
      task.error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      watch.stop();
      _tokens.remove(track.id);
      notifyListeners();
    }
  }

  void cancel(String id) => _tokens[id]?.cancel('Cancelled by user');

  Future<void> retry(String id) async {
    final task = tasks[id];
    if (task != null) await download(task.track);
  }

  Future<void> removeDownload(Track track) async {
    try {
      final file = File(track.audioUrl);
      if (await file.exists()) await file.delete();
    } catch (_) {}
    downloaded.removeWhere((t) => t.id == track.id);
    tasks.remove(track.id);
    await _save();
    notifyListeners();
  }

  Future<void> pickLocalSongs() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
      withData: false,
    );
    if (result == null) return;
    for (final item in result.files) {
      final path = item.path;
      if (path == null || path.isEmpty) continue;
      final id = 'local_${path.hashCode}';
      localSongs.removeWhere((t) => t.id == id);
      localSongs.add(Track(
        id: id,
        title: item.name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
        artist: 'On this device',
        album: 'Local audio',
        imageUrl: '',
        audioUrl: path,
        duration: 0,
      ));
    }
    await _save();
    notifyListeners();
  }

  Future<void> removeLocalSong(Track track) async {
    localSongs.removeWhere((t) => t.id == track.id);
    await _save();
    notifyListeners();
  }

  @override
  void dispose() {
    for (final token in _tokens.values) {
      token.cancel('Service disposed');
    }
    _dio.close(force: true);
    super.dispose();
  }
}
