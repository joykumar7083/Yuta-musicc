import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Background-owned player. The AudioService foreground service, not the
/// Activity, owns this AudioPlayer and publishes the system media session.
class YutaAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  ConcatenatingAudioSource? _playlist;
  final List<MediaItem> _items = [];

  YutaAudioHandler() {
    _player.playbackEventStream.listen((_) => _publish(), onError: (Object e, StackTrace s) {
      playbackState.add(playbackState.value.copyWith(processingState: AudioProcessingState.error));
      customEvent.add({'type': 'error', 'message': e.toString()});
    });
    _player.playerStateStream.listen((_) => _publish());
    _player.currentIndexStream.listen((i) {
      if (i != null && i >= 0 && i < _items.length) mediaItem.add(_items[i]);
      _publish();
    });
    _player.shuffleModeEnabledStream.listen((v) {
      shuffleMode.add(v ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none);
      _publish();
    });
    _player.loopModeStream.listen((v) {
      repeatMode.add(v == LoopMode.one ? AudioServiceRepeatMode.one :
          v == LoopMode.all ? AudioServiceRepeatMode.all : AudioServiceRepeatMode.none);
      _publish();
    });
    _publish();
  }

  MediaItem _makeItem(Map<String, dynamic> m) {
    final url = (m['audioUrl'] ?? '').toString();
    final art = (m['imageUrl'] ?? '').toString();
    final seconds = m['duration'] is num ? (m['duration'] as num).toInt() :
        int.tryParse((m['duration'] ?? '0').toString()) ?? 0;
    return MediaItem(
      id: (m['id'] ?? url).toString(),
      title: (m['title'] ?? 'Unknown track').toString(),
      artist: (m['artist'] ?? 'Unknown artist').toString(),
      album: (m['album'] ?? '').toString(),
      artUri: art.isEmpty ? null : Uri.tryParse(art),
      duration: seconds > 0 ? Duration(seconds: seconds) : null,
      extras: {'audioUrl': url, 'imageUrl': art, 'trackId': (m['id'] ?? '').toString()},
    );
  }

  AudioSource _source(MediaItem item) {
    final raw = (item.extras?['audioUrl'] ?? item.id).toString().trim();
    return AudioSource.uri(Uri.parse(raw), tag: item);
  }

  void _publish() {
    final s = _player.playerState;
    final p = switch (s.processingState) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
    playbackState.add(PlaybackState(
      controls: [MediaControl.skipToPrevious,
        s.playing ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext],
      systemActions: const {MediaAction.seek, MediaAction.seekForward, MediaAction.seekBackward},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: p,
      playing: s.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _player.currentIndex,
    ));
  }

  @override
  Future<void> play() async {
    unawaited(_player.play().catchError((Object e) {
      customEvent.add({'type': 'error', 'message': e.toString()});
    }));
    _publish();
  }
  @override
  Future<void> pause() async { await _player.pause(); _publish(); }
  @override
  Future<void> stop() async { await _player.stop(); await super.stop(); _publish(); }
  @override
  Future<void> seek(Duration position) => _player.seek(position);
  @override
  Future<void> skipToNext() async { if (_player.hasNext) await _player.seekToNext(); }
  @override
  Future<void> skipToPrevious() async {
    if (_player.hasPrevious) { await _player.seekToPrevious(); }
    else if (_player.currentIndex != null) { await _player.seek(Duration.zero); }
  }
  @override
  Future<void> skipToQueueItem(int index) async {
    if (index >= 0 && index < _items.length) await _player.seek(Duration.zero, index: index);
  }
  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode mode) async {
    final enabled = mode != AudioServiceShuffleMode.none;
    if (enabled && !_player.shuffleModeEnabled) await _player.shuffle();
    await _player.setShuffleModeEnabled(enabled);
    shuffleMode.add(enabled ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none);
    _publish();
  }
  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode mode) async {
    final loop = mode == AudioServiceRepeatMode.one ? LoopMode.one :
        (mode == AudioServiceRepeatMode.all || mode == AudioServiceRepeatMode.group)
            ? LoopMode.all : LoopMode.off;
    await _player.setLoopMode(loop);
    repeatMode.add(loop == LoopMode.one ? AudioServiceRepeatMode.one :
        loop == LoopMode.all ? AudioServiceRepeatMode.all : AudioServiceRepeatMode.none);
    _publish();
  }
  @override
  Future<void> setSpeed(double value) async { await _player.setSpeed(value); _publish(); }

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    final a = extras ?? const <String, dynamic>{};
    if (name == 'loadQueue') {
      final raw = a['tracks'];
      final start = (a['start'] as num?)?.toInt() ?? 0;
      if (raw is! List || raw.isEmpty || start < 0 || start >= raw.length) return null;
      _items..clear()..addAll(raw.whereType<Map>().map((m) => _makeItem(Map<String, dynamic>.from(m))));
      queue.add(List<MediaItem>.unmodifiable(_items));
      _playlist = ConcatenatingAudioSource(useLazyPreparation: true, children: _items.map(_source).toList());
      await _player.setAudioSource(_playlist!, initialIndex: start, initialPosition: Duration.zero);
      if (_player.currentIndex != null) mediaItem.add(_items[_player.currentIndex!]);
      await play();
    } else if (name == 'insertTrack' || name == 'appendTrack') {
      final raw = a['track'];
      if (raw is! Map) return null;
      final item = _makeItem(Map<String, dynamic>.from(raw));
      if (_playlist == null || _items.isEmpty) {
        return customAction('loadQueue', {'tracks': [raw], 'start': 0});
      }
      final current = _player.currentIndex ?? 0;
      final at = name == 'insertTrack' ? (current + 1).clamp(0, _items.length).toInt() : _items.length;
      _items.insert(at, item);
      await _playlist!.insert(at, _source(item));
      queue.add(List<MediaItem>.unmodifiable(_items));
    } else if (name == 'removeTrack') {
      final at = (a['index'] as num?)?.toInt();
      if (at != null && _playlist != null && at >= 0 && at < _items.length &&
          at != _player.currentIndex) {
        _items.removeAt(at);
        await _playlist!.removeAt(at);
        queue.add(List<MediaItem>.unmodifiable(_items));
      }
    }
    _publish();
    return null;
  }

  @override
  Future<void> onTaskRemoved() async {
    // Keep playing: the foreground AudioService must outlive the Activity task.
  }
}
