import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/library_service.dart';
import '../services/permission_service.dart';
import '../services/player_service.dart';
import 'common.dart';
import 'dialogs.dart';
import 'home_tab.dart';
import 'library_tab.dart';
import 'mini_player.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = context.read<PlayerService>();
      final lib = context.read<LibraryService>();
      p.onError = (msg) => showMessage(context, 'Playback error', msg);
      p.onTrackStart = lib.addRecent;
      await _checkNotifications();
    });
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

  @override
  void dispose() {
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
    return Scaffold(
      extendBody: true,
      body: FadeTransition(
        opacity: _fade,
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab,
            children: const [HomeTab(), SearchTab(), LibraryTab()],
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
