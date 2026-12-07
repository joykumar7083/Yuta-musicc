import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/track.dart';

class PlayerService extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();
  final Random _rnd = Random();

  List<Track> queue = [];
  int index = -1;
  bool shuffle = false;
  LoopMode loop = LoopMode.off;
  bool loading = false;
  void Function(String message)? onError;

  PlayerService() {
    _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) {
        _onComplete();
      }
      notifyListeners();
    });
  }

  Track? get current =>
      (index >= 0 && index < queue.length) ? queue[index] : null;
  bool get playing => _player.playing;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  Future<void> playQueue(List<Track> tracks, int start) async {
    queue = List.of(tracks);
    index = start;
    await _load();
  }

  Future<void> _load() async {
    final t = current;
    if (t == null) return;
    loading = true;
    notifyListeners();
    try {
      await _player.setUrl(t.audioUrl);
      loading = false;
      notifyListeners();
      _player.play();
    } catch (e) {
      loading = false;
      notifyListeners();
      onError?.call('Could not play "${t.title}". Check your internet.');
    }
  }

  Future<void> _onComplete() async {
    if (loop == LoopMode.one) {
      await _player.seek(Duration.zero);
      _player.play();
    } else {
      await next(auto: true);
    }
  }

  Future<void> next({bool auto = false}) async {
    if (queue.isEmpty) return;
    if (shuffle && queue.length > 1) {
      int n;
      do {
        n = _rnd.nextInt(queue.length);
      } while (n == index);
      index = n;
    } else if (index + 1 < queue.length) {
      index++;
    } else if (loop == LoopMode.all) {
      index = 0;
    } else {
      if (auto) {
        await _player.pause();
        await _player.seek(Duration.zero);
        notifyListeners();
      }
      return;
    }
    await _load();
  }

  Future<void> previous() async {
    if (queue.isEmpty) return;
    if (_player.position > const Duration(seconds: 3) || index == 0) {
      await _player.seek(Duration.zero);
      return;
    }
    index--;
    await _load();
  }

  Future<void> togglePlay() async {
    if (current == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
    notifyListeners();
  }

  Future<void> seek(Duration d) => _player.seek(d);

  void toggleShuffle() {
    shuffle = !shuffle;
    notifyListeners();
  }

  void cycleLoop() {
    loop = switch (loop) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    notifyListeners();
  }

  void removeFromQueue(int i) {
    if (i < 0 || i >= queue.length || i == index) return;
    queue.removeAt(i);
    if (i < index) index--;
    notifyListeners();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
