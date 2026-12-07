import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/library_service.dart';
import '../services/player_service.dart';
import 'common.dart';
import 'dialogs.dart';
import 'home_tab.dart';
import 'library_tab.dart';
import 'mini_player.dart';
import 'search_tab.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<PlayerService>();
      final lib = context.read<LibraryService>();
      p.onError = (msg) => showMessage(context, 'Playback error', msg);
      p.onTrackStart = lib.addRecent;
    });
  }

  Widget _navItem(int i, IconData off, IconData on, String label) {
    final sel = _tab == i;
    final color = sel ? Colors.white : Colors.white54;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _tab = i);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(sel ? on : off, color: color, size: 25),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(fontSize: 10, color: color)),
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
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab,
          children: const [HomeTab(), SearchTab(), LibraryTab()],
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
