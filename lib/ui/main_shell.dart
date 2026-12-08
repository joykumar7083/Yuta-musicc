import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/track.dart';
import '../services/connectivity_service.dart';
import '../services/device_music_service.dart';
import '../services/jiosaavn_source.dart';
import '../services/library_service.dart';
import '../services/music_source.dart';
import '../services/permission_service.dart';
import '../services/player_service.dart';
import '../services/settings_service.dart';
import 'common.dart';
import 'dialogs.dart';
import 'glass_dialog.dart';
import 'home_tab.dart';
import 'library_tab.dart';
import 'mini_player.dart';
import 'offline_screen.dart';
import 'search_tab.dart';
import 'theme.dart';
import 'toast.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _tab = 0;
  late final AnimationController _fade = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 280), value: 1);

  ConnectivityService? _conn;
  bool _offlineShown = false;
  bool _dialogOpen = false;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final p = context.read<PlayerService>();
      final lib = context.read<LibraryService>();
      final conn = context.read<ConnectivityService>();
      _conn = conn;
      conn.addListener(_onConn);
      p.onError = (msg) => showMessage(context, 'Playback error', msg);
      p.onTrackStart = (t) {
        lib.addRecent(t);
        _autoplay(t);
      };
      _onConn();
      await _checkNotifications();
      await _askStorage();
    });
  }

  /// Shows the iOS-style "No Internet" dialog once per outage.
  void _onConn() {
    if (!mounted) return;
    final conn = _conn;
    if (conn == null) return;
    if (!conn.online) {
      final settings = context.read<SettingsService>();
      if (settings.offlineAlert && !_offlineShown) {
        _offlineShown = true;
        _showOfflineDialog();
      }
    } else if (_offlineShown) {
      _offlineShown = false;
      if (_dialogOpen) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      showToast(
        context,
        'You are back online.',
        title: 'Connected',
        type: ToastType.info,
      );
    }
  }

  void _showOfflineDialog() {
    _dialogOpen = true;
    showIosDialog(
      context,
      icon: Icons.wifi_off_rounded,
      iconColor: Colors.orangeAccent,
      title: 'No Internet Connection',
      message:
          'You are offline. You can still listen to your downloaded songs and the music saved on your phone.',
      actions: [
        IosAction('Play Offline Music', primary: true, onTap: _openOffline),
        IosAction('Try Again', onTap: () => _conn?.check()),
        const IosAction('Dismiss'),
      ],
    ).then((_) {
      _dialogOpen = false;
    });
  }

  void _openOffline() {
    if (!mounted) return;
    Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const OfflineScreen()));
  }

  /// Android 13+ needs a runtime permission for the notification / lock-screen
  /// song controls to appear.
  Future<void> _checkNotifications() async {
    final ok = await ensureNotificationPermission();
    if (ok) return;
    final first = await consumeNotificationHint();
    if (!first || !mounted) return;
    showToast(
      context,
      'Allow notifications in Settings to get song controls on your lock screen and notification bar.',
      title: 'Notifications are off',
      type: ToastType.info,
      duration: const Duration(seconds: 5),
    );
  }

  /// First launch: ask to read the songs saved on the phone.
  Future<void> _askStorage() async {
    if (!mounted) return;
    final dev = context.read<DeviceMusicService>();
    if (dev.granted) {
      if (dev.lastScan == null) dev.scan();
      return;
    }
    if (dev.asked) return;
    await showIosDialog(
      context,
      icon: Icons.library_music_rounded,
      title: 'Find your music',
      message:
          'Allow storage access so YUTA Music can show every song saved on your phone.',
      actions: [
        IosAction('Allow Access', primary: true, onTap: dev.requestAccess),
        IosAction('Not Now', onTap: dev.markAsked),
      ],
    );
  }

  /// When the queue is about to end, add similar songs (Spotify-style autoplay).
  Future<void> _autoplay(Track t) async {
    if (!mounted || _fetching) return;
    if (!context.read<SettingsService>().autoplay) return;
    final p = context.read<PlayerService>();
    if (p.index < p.queue.length - 1) return;
    if (!t.audioUrl.startsWith('http')) return;
    final src = context.read<MusicSource>();
    if (src is! JioSaavnSource) return;
    _fetching = true;
    try {
      final list = await src.suggestions(t.id);
      final ids = p.queue.map((e) => e.id).toSet();
      var added = 0;
      for (final s in list) {
        if (added >= 8) break;
        if (ids.add(s.id)) {
          await p.addToQueue(s);
          added++;
        }
      }
    } catch (_) {
      // Autoplay is best-effort.
    } finally {
      _fetching = false;
    }
  }

  @override
  void dispose() {
    _conn?.removeListener(_onConn);
    _fade.dispose();
    super.dispose();
  }

  Widget _navItem(int i, IconData off, IconData on, String label) {
    final sel = _tab == i;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_tab == i) return;
          HapticFeedback.selectionClick();
          setState(() => _tab = i);
          _fade.forward(from: 0.35);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                    horizontal: sel ? 18 : 10, vertical: 3),
                decoration: BoxDecoration(
                  color: sel ? kGreen.withAlpha(46) : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: AnimatedScale(
                  scale: sel ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(sel ? on : off,
                      color: sel ? kGreen : Colors.white54, size: 24),
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 10,
                  color: sel ? Colors.white : Colors.white54,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final online = context.watch<ConnectivityService>().online;
    return Scaffold(
      extendBody: true,
      body: FadeTransition(
        opacity: _fade,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, anim) => SizeTransition(
                  sizeFactor: anim,
                  axisAlignment: -1,
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: online
                    ? const SizedBox.shrink(key: ValueKey('online'))
                    : _OfflinePill(
                        key: const ValueKey('offline'),
                        onTap: _openOffline,
                      ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: const [HomeTab(), SearchTab(), LibraryTab()],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          Glass(
            color: const Color(0xCC121212),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  _navItem(0, Icons.home_outlined, Icons.home_filled, 'Home'),
                  _navItem(1, Icons.search, Icons.search, 'Search'),
                  _navItem(2, Icons.library_music_outlined, Icons.library_music,
                      'Your Library'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflinePill extends StatelessWidget {
  final VoidCallback onTap;
  const _OfflinePill({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 2),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.orangeAccent.withAlpha(36),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orangeAccent.withAlpha(90)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, size: 16, color: Colors.orangeAccent),
            SizedBox(width: 8),
            Text('Offline mode  \u2022  Tap to play offline music',
                style: TextStyle(fontSize: 12.5, color: Colors.orangeAccent)),
          ],
        ),
      ),
    );
  }
}
