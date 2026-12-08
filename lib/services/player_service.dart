import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';

/// App-facing controller. The AudioService handler owns the real player.
class PlayerService extends ChangeNotifier {
  final AudioHandler _handler;
  final List<StreamSubscription<dynamic>> _subs = [];
  List<Track> queue = [];
  int index = -1;
  bool loading = false;
  bool _playing = false, _shuffle = false;
  LoopMode _loop = LoopMode.off;
  double speed = 1.0;
  DateTime? sleepEndsAt;
  bool sleepAtEndOfTrack = false;
  int _sleepTrackIndex = -1;
  Timer? _sleepTimer;
  void Function(String message)? onError;
  void Function(Track track)? onTrackStart;

  PlayerService(this._handler) {
    _subs.add(_handler.playbackState.listen((s) {
      loading = s.processingState == AudioProcessingState.loading ||
          s.processingState == AudioProcessingState.buffering;
      _playing = s.playing;
      final i = s.queueIndex;
      if (i != null && i >= 0 && i < queue.length && i != index) {
        if (sleepAtEndOfTrack && i != _sleepTrackIndex) { _handler.pause(); _clearSleep(); }
        index = i;
        if (current != null) onTrackStart?.call(current!);
      }
      if (s.processingState == AudioProcessingState.completed && sleepAtEndOfTrack) _clearSleep();
      notifyListeners();
    }));
    _subs.add(_handler.shuffleMode.listen((m) { _shuffle = m != AudioServiceShuffleMode.none; notifyListeners(); }));
    _subs.add(_handler.repeatMode.listen((m) {
      _loop = m == AudioServiceRepeatMode.one ? LoopMode.one :
          (m == AudioServiceRepeatMode.all || m == AudioServiceRepeatMode.group) ? LoopMode.all : LoopMode.off;
      notifyListeners();
    }));
    _subs.add(_handler.mediaItem.listen((m) { if (m != null && current != null) onTrackStart?.call(current!); }));
    _subs.add(_handler.customEvent.listen((e) {
      if (e is Map && e['type'] == 'error') onError?.call('Audio playback failed: ' + e['message'].toString());
    }));
  }

  Track? get current => index >= 0 && index < queue.length ? queue[index] : null;
  bool get playing => _playing;
  bool get shuffle => _shuffle;
  LoopMode get loop => _loop;
  Stream<Duration> get positionStream => AudioService.position;
  Stream<Duration?> get durationStream => _handler.mediaItem.map((m) => m?.duration).distinct();

  Future<void> _action(String name, [Map<String, dynamic>? args]) async {
    try { await _handler.customAction(name, args); }
    catch (e) { loading = false; notifyListeners(); onError?.call('Playback command failed: ' + e.toString()); }
  }
  Future<void> playQueue(List<Track> tracks, int start) async {
    if (tracks.isEmpty || start < 0 || start >= tracks.length) return;
    queue = List.of(tracks); index = start; loading = true; notifyListeners();
    await _action('loadQueue', {'tracks': queue.map((t) => t.toJson()).toList(), 'start': start});
  }
  Future<void> jumpTo(int i) async {
    if (i < 0 || i >= queue.length) return;
    index = i; await _handler.skipToQueueItem(i); await _handler.play(); notifyListeners();
  }
  Future<void> playNext(Track t) async {
    if (queue.isEmpty) { await playQueue([t], 0); return; }
    queue.insert((index + 1).clamp(0, queue.length).toInt(), t);
    await _action('insertTrack', {'track': t.toJson()}); notifyListeners();
  }
  Future<void> addToQueue(Track t) async {
    if (queue.isEmpty) { await playQueue([t], 0); return; }
    queue.add(t); await _action('appendTrack', {'track': t.toJson()}); notifyListeners();
  }
  Future<void> removeFromQueue(int i) async {
    if (i < 0 || i >= queue.length || i == index) return;
    queue.removeAt(i); await _action('removeTrack', {'index': i}); notifyListeners();
  }
  Future<void> next() => _handler.skipToNext();
  Future<void> previous() => _handler.skipToPrevious();
  Future<void> seek(Duration d) => _handler.seek(d);
  Future<void> togglePlay() async {
    if (current == null) return;
    if (_playing) { await _handler.pause(); } else { await _handler.play(); }
  }
  Future<void> toggleShuffle() => _handler.setShuffleMode(_shuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all);
  Future<void> cycleLoop() {
    final m = _loop == LoopMode.off ? AudioServiceRepeatMode.all :
        _loop == LoopMode.all ? AudioServiceRepeatMode.one : AudioServiceRepeatMode.none;
    return _handler.setRepeatMode(m);
  }
  Future<void> setSpeed(double v) async { speed = v; await _handler.setSpeed(v); notifyListeners(); }
  void setSleepTimer(Duration d) {
    _sleepTimer?.cancel(); sleepAtEndOfTrack = false; sleepEndsAt = DateTime.now().add(d);
    _sleepTimer = Timer(d, () { _handler.pause(); _clearSleep(); }); notifyListeners();
  }
  void sleepAfterTrack() {
    _sleepTimer?.cancel(); _sleepTimer = null; sleepEndsAt = null;
    sleepAtEndOfTrack = true; _sleepTrackIndex = index; notifyListeners();
  }
  void cancelSleep() => _clearSleep();
  void _clearSleep() {
    _sleepTimer?.cancel(); _sleepTimer = null; sleepEndsAt = null;
    sleepAtEndOfTrack = false; notifyListeners();
  }
  String? get sleepLabel {
    if (sleepAtEndOfTrack) return 'End of track';
    final end = sleepEndsAt; if (end == null) return null;
    final left = end.difference(DateTime.now()); if (left.isNegative) return null;
    return ((left.inSeconds / 60).ceil()).toString() + ' min';
  }
  @override
  void dispose() {
    _sleepTimer?.cancel();
    for (final s in _subs) { s.cancel(); }
    super.dispose();
  }
}
