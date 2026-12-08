import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../services/connectivity_service.dart';
import '../services/device_music_service.dart';
import '../services/download_service.dart';
import '../services/jiosaavn_source.dart';
import '../services/music_source.dart';
import '../services/permission_service.dart';
import '../services/settings_service.dart';
import 'animations.dart';
import 'developer_screen.dart';
import 'device_songs_screen.dart';
import 'dialogs.dart';
import 'glass_dialog.dart';
import 'library_tab.dart';
import 'sheets.dart';
import 'theme.dart';
import 'yuta_logo.dart';

const _qualities = <(String, String)>[
  ('320kbps', '320 kbps \u2022 Best'),
  ('160kbps', '160 kbps \u2022 High'),
  ('96kbps', '96 kbps \u2022 Normal'),
  ('48kbps', '48 kbps \u2022 Data saver'),
];

class YutaSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const YutaSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 50,
        height: 30,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? kGreen : const Color(0xFF3A3A3C),
          borderRadius: BorderRadius.circular(20),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 4)],
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _pickQuality(BuildContext context) {
    final s = context.read<SettingsService>();
    final src = context.read<MusicSource>();
    return showGlassSheet<void>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Streaming quality',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          for (final q in _qualities)
            ListTile(
              title: Text(q.$2),
              trailing: s.quality == q.$1
                  ? const Icon(Icons.check, color: kGreen)
                  : null,
              onTap: () {
                HapticFeedback.selectionClick();
                s.setQuality(q.$1);
                if (src is JioSaavnSource) src.setQuality(q.$1);
                Navigator.pop(ctx);
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _notifications(BuildContext context) async {
    final ok = await ensureNotificationPermission();
    if (!ok) {
      await openAppSettings();
      return;
    }
    if (context.mounted) {
      showMessage(context, 'Notifications are on',
          'Song controls will appear in your notification bar and lock screen.');
    }
  }

  Future<void> _battery(BuildContext context) async {
    var granted = false;
    try {
      granted = (await Permission.ignoreBatteryOptimizations.request()).isGranted;
    } catch (_) {}
    if (!context.mounted) return;
    showMessage(
      context,
      granted ? 'Background playback is on' : 'Background playback',
      granted
          ? 'Music keeps playing even when you close the app.'
          : 'Allow "No restrictions" for YUTA Music in battery settings so music never stops in the background.',
    );
  }

  Future<void> _deleteDownloads(BuildContext context) async {
    final dl = context.read<DownloadService>();
    if (dl.downloaded.isEmpty) {
      showMessage(context, 'Nothing to delete', 'You have no downloaded songs.');
      return;
    }
    await showIosDialog(
      context,
      icon: Icons.delete_forever_rounded,
      iconColor: const Color(0xFFFF453A),
      title: 'Delete all downloads?',
      message: '${dl.downloaded.length} offline songs will be removed from this phone.',
      dismissible: true,
      actions: [
        IosAction('Delete all', destructive: true, onTap: () async {
          for (final t in List.of(dl.downloaded)) {
            await dl.removeDownload(t);
          }
        }),
        const IosAction('Cancel'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final dl = context.watch<DownloadService>();
    final dev = context.watch<DeviceMusicService>();
    final conn = context.watch<ConnectivityService>();
    final bottom = MediaQuery.of(context).padding.bottom + 90;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottom),
        children: [
          FadeSlideIn(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [kGreen.withAlpha(70), kSurface],
                ),
                border: Border.all(color: kGreen.withAlpha(60)),
              ),
              child: const Row(
                children: [
                  YutaMark(size: 54),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        YutaWordmark(fontSize: 16),
                        SizedBox(height: 4),
                        Text('Version 1.4.0',
                            style: TextStyle(color: Colors.white60, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _Group(delay: 80, title: 'PLAYBACK', children: [
            _Tile(
              icon: Icons.graphic_eq_rounded,
              color: kGreen,
              title: 'Streaming quality',
              subtitle: s.quality,
              onTap: () => _pickQuality(context),
            ),
            _Tile(
              icon: Icons.auto_awesome_rounded,
              color: const Color(0xFFB07CFF),
              title: 'Autoplay similar songs',
              subtitle: 'Keep music going when your queue ends',
              trailing: YutaSwitch(value: s.autoplay, onChanged: s.setAutoplay),
            ),
          ]),
          _Group(delay: 140, title: 'BACKGROUND & NOTIFICATIONS', children: [
            _Tile(
              icon: Icons.notifications_active_rounded,
              color: const Color(0xFFFFB84D),
              title: 'Song controls in notification',
              subtitle: 'Play, pause and skip from the notification bar',
              onTap: () => _notifications(context),
            ),
            _Tile(
              icon: Icons.battery_charging_full_rounded,
              color: const Color(0xFF4DA3FF),
              title: 'Keep playing in background',
              subtitle: 'Stop Android from closing the music',
              onTap: () => _battery(context),
            ),
          ]),
          _Group(delay: 200, title: 'LIBRARY & STORAGE', children: [
            _Tile(
              icon: Icons.phone_android_rounded,
              color: const Color(0xFF4DA3FF),
              title: 'Songs on this phone',
              subtitle: dev.granted
                  ? '${dev.songs.length} songs found'
                  : 'Tap to allow storage access',
              onTap: () => _push(context, const DeviceSongsScreen()),
            ),
            _Tile(
              icon: Icons.download_done_rounded,
              color: kGreen,
              title: 'Offline downloads',
              subtitle: '${dl.downloaded.length} songs saved',
              onTap: () => _push(context, const OfflineDownloadsScreen()),
            ),
            _Tile(
              icon: Icons.delete_outline_rounded,
              color: const Color(0xFFFF453A),
              title: 'Delete all downloads',
              subtitle: 'Free up storage space',
              onTap: () => _deleteDownloads(context),
            ),
          ]),
          _Group(delay: 260, title: 'NETWORK', children: [
            _Tile(
              icon: Icons.wifi_off_rounded,
              color: Colors.orangeAccent,
              title: 'No-internet alert',
              subtitle: 'Show a dialog and open offline music',
              trailing: YutaSwitch(
                  value: s.offlineAlert, onChanged: s.setOfflineAlert),
            ),
            _Tile(
              icon: conn.online ? Icons.wifi_rounded : Icons.signal_wifi_off_rounded,
              color: conn.online ? kGreen : Colors.orangeAccent,
              title: 'Connection',
              subtitle: conn.online ? 'Online' : 'Offline',
              onTap: conn.check,
            ),
          ]),
          _Group(delay: 320, title: 'ABOUT', children: [
            _Tile(
              icon: Icons.person_rounded,
              color: const Color(0xFFB07CFF),
              title: 'Developer',
              subtitle: 'YUTA \u8907',
              onTap: () => _push(context, const DeveloperScreen()),
            ),
            _Tile(
              icon: Icons.send_rounded,
              color: const Color(0xFF229ED9),
              title: 'Telegram',
              subtitle: '@YUTA_005',
              onTap: () => openTelegram(context),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final int delay;
  final List<Widget> children;
  const _Group({required this.title, required this.delay, required this.children});

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      delay: Duration(milliseconds: delay),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 22, 6, 8),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    color: Colors.white54,
                    fontWeight: FontWeight.w700)),
          ),
          Container(
            decoration: BoxDecoration(
              color: kSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    const Divider(
                        height: 0.5,
                        thickness: 0.5,
                        indent: 62,
                        color: Colors.white12),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  const _Tile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: color.withAlpha(40),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.white54)),
                ],
              ),
            ),
            trailing ??
                (onTap != null
                    ? const Icon(Icons.chevron_right_rounded,
                        color: Colors.white38)
                    : const SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}
