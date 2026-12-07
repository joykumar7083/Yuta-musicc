import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../models/track.dart';

class PlayerService extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();
  ConcatenatingAudioSource? _source;

  List<Track> queue = [];
  int index = -1;
  bool loading = false;
  double speed = 1.0;

  DateTime? sleepEndsAt;
  bool sleepAtEndOfTrack = false;
  int _sleepTrackIndex = -1;
  Timer? _sleepTimer;

  void Function(String message)? onError;
  void Function(Track track)? onTrackStart;

  PlayerService() {
    _player.currentIndexStream.listen((i) {
      if (i == null) return;
      if (sleepAtEndOfTrack && i != _sleepTrackIndex) {
        _player.pause();
        _clearSleep();
      }
      index = i;
      final t = current;
      if (t != null) onTrackStart?.call(t);
      notifyListeners();
    });
    _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed && sleepAtEndOfTrack) {
        _clearSleep();
      }
      notifyListeners();
    });
    _player.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace st) {
      loading = false;
      notifyListeners();
      onError?.call('Audio stream failed: ${_friendlyError(e)}');
    });
  }

  Track? get current =>
      (index >= 0 && index < queue.length) ? queue[index] : null;
  bool get playing => _player.playing;
  bool get shuffle => _player.shuffleModeEnabled;
  LoopMode get loop => _player.loopMode;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  String _friendlyError(Object error) {
    final raw = error.toString();
    if (raw.contains('SocketException') || raw.contains('Failed host lookup')) {
      return 'Internet/server connection failed. Check your connection.';
    }
    if (raw.contains('403') || raw.contains('401')) {
      return 'Audio link expired or access was denied. Search the song again.';
    }
    if (raw.contains('404')) return 'Audio file was not found by the music server.';
    if (raw.contains('FormatException') || raw.contains('Invalid argument')) {
      return 'The audio URL returned by the API is invalid.';
    }
    final clean = raw.replaceFirst('Exception: ', '');
    return clean.substring(0, clean.length.clamp(0, 180).toInt());
  }

  AudioSource _src(Track t) {
    final raw = t.audioUrl
        .replaceAll('\u0004', '')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .trim();
    final parsed = Uri.parse(raw);
    final uri = parsed.hasScheme ? parsed : Uri.file(raw);
    return AudioSource.uri(
      uri,
      tag: MediaItem(
        id: t.id,
        title: t.title,
        artist: t.artist,
        album: t.album,
        artUri: t.imageUrl.isEmpty ? null : Uri.tryParse(t.imageUrl),
        duration: t.duration > 0 ? Duration(seconds: t.duration) : null,
      ),
    );
  }

  Future<void> playQueue(List<Track> tracks, int start) async {
    if (tracks.isEmpty || start < 0 || start >= tracks.length) return;
    queue = List.of(tracks);
    index = start;
    _source = ConcatenatingAudioSource(children: queue.map(_src).toList());
    loading = true;
    notifyListeners();
    try {
      await _player.setAudioSource(_source!,
          initialIndex: start, initialPosition: Duration.zero);
      loading = false;
      notifyListeners();
      await _player.play();
    } catch (e) {
      loading = false;
      notifyListeners();
      onError?.call('Could not start playback: ${_friendlyError(e)}');
    }
  }

  Future<void> jumpTo(int i) async {
    if (i < 0 || i >= queue.length) return;
    await _player.seek(Duration.zero, index: i);
    _player.play();
  }

  Future<void> playNext(Track t) async {
    if (_source == null || queue.isEmpty) {
      await playQueue([t], 0);
      return;
    }
    final at = index + 1;
    queue.insert(at, t);
    await _source!.insert(at, _src(t));
    notifyListeners();
  }

  Future<void> addToQueue(Track t) async {
    if (_source == null || queue.isEmpty) {
      await playQueue([t], 0);
      return;
    }
    queue.add(t);
    await _source!.add(_src(t));
    notifyListeners();
  }

  Future<void> removeFromQueue(int i) async {
    if (_source == null || i < 0 || i >= queue.length || i == index) return;
    queue.removeAt(i);
    await _source!.removeAt(i);
    notifyListeners();
  }

  Future<void> next() => _player.seekToNext();
  Future<void> previous() => _player.seekToPrevious();
  Future<void> seek(Duration d) => _player.seek(d);

  Future<void> togglePlay() async {
    if (current == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
    notifyListeners();
  }

  Future<void> toggleShuffle() async {
    final enable = !_player.shuffleModeEnabled;
    if (enable) await _player.shuffle();
    await _player.setShuffleModeEnabled(enable);
    notifyListeners();
  }

  Future<void> cycleLoop() async {
    final next = switch (_player.loopMode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    await _player.setLoopMode(next);
    notifyListeners();
  }

  Future<void> setSpeed(double s) async {
    speed = s;
    await _player.setSpeed(s);
    notifyListeners();
  }

  void setSleepTimer(Duration d) {
    _sleepTimer?.cancel();
    sleepAtEndOfTrack = false;
    sleepEndsAt = DateTime.now().add(d);
    _sleepTimer = Timer(d, () {
      _player.pause();
      _clearSleep();
    });
    notifyListeners();
  }

  void sleepAfterTrack() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepEndsAt = null;
    sleepAtEndOfTrack = true;
    _sleepTrackIndex = index;
    notifyListeners();
  }

  void cancelSleep() => _clearSleep();

  void _clearSleep() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepEndsAt = null;
    sleepAtEndOfTrack = false;
    notifyListeners();
  }

  String? get sleepLabel {
    if (sleepAtEndOfTrack) return 'End of track';
    final end = sleepEndsAt;
    if (end == null) return null;
    final left = end.difference(DateTime.now());
    if (left.isNegative) return null;
    return '${(left.inSeconds / 60).ceil()} min';
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _player.dispose();
    super.dispose();
  }
}
