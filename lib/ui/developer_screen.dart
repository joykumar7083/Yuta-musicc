import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'animations.dart';
import 'dialogs.dart';
import 'theme.dart';
import 'yuta_logo.dart';

const String kTelegramUrl = 'https://t.me/YUTA_005';

Future<void> openTelegram(BuildContext context) async {
  HapticFeedback.selectionClick();
  var opened = false;
  try {
    opened = await launchUrl(Uri.parse(kTelegramUrl),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened && context.mounted) {
    showMessage(context, 'Could not open Telegram',
        'Open Telegram and search @YUTA_005.');
  }
}

/// Telegram paper-plane logo (drawn in code, no asset needed).
class TelegramLogo extends StatelessWidget {
  final double size;
  const TelegramLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: const CustomPaint(painter: _TelegramPainter()),
      );
}

class _TelegramPainter extends CustomPainter {
  const _TelegramPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF37AEE2), Color(0xFF1E96C8)],
      ).createShader(rect);
    canvas.drawCircle(Offset(s / 2, s / 2), s / 2, bg);
    final plane = Path()
      ..moveTo(s * 0.22, s * 0.50)
      ..lineTo(s * 0.78, s * 0.28)
      ..lineTo(s * 0.68, s * 0.74)
      ..lineTo(s * 0.50, s * 0.61)
      ..lineTo(s * 0.41, s * 0.71)
      ..lineTo(s * 0.40, s * 0.58)
      ..lineTo(s * 0.70, s * 0.35)
      ..lineTo(s * 0.34, s * 0.54)
      ..close();
    canvas.drawPath(plane, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class DeveloperScreen extends StatefulWidget {
  const DeveloperScreen({super.key});

  @override
  State<DeveloperScreen> createState() => _DeveloperScreenState();
}

class _DeveloperScreenState extends State<DeveloperScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
      vsync: this, duration: const Duration(seconds: 6))
    ..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B3D1E), kBg],
          ),
        ),
        child: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 32),
            children: [
              FadeSlideIn(
                child: Center(
                  child: SizedBox(
                    width: 150,
                    height: 150,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RotationTransition(
                          turns: _spin,
                          child: Container(
                            width: 150,
                            height: 150,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(colors: [
                                Color(0xFF2EE66B),
                                Color(0x001DB954),
                                Color(0xFF00E0A4),
                                Color(0x001DB954),
                                Color(0xFF2EE66B),
                              ]),
                            ),
                          ),
                        ),
                        Container(
                          width: 138,
                          height: 138,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF0E1A13),
                          ),
                          alignment: Alignment.center,
                          child: const Text('\u8907',
                              style: TextStyle(
                                  fontSize: 64,
                                  fontWeight: FontWeight.w700,
                                  color: kGreen)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const FadeSlideIn(
                delay: Duration(milliseconds: 120),
                child: Center(
                  child: Text('YUTA \u8907',
                      style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5)),
                ),
              ),
              const SizedBox(height: 4),
              const FadeSlideIn(
                delay: Duration(milliseconds: 180),
                child: Center(
                  child: Text('Developer of YUTA Music',
                      style: TextStyle(color: Colors.white60)),
                ),
              ),
              const SizedBox(height: 22),
              FadeSlideIn(
                delay: const Duration(milliseconds: 240),
                child: _InfoRow(
                  icon: Icons.cake_rounded,
                  color: const Color(0xFFFFB84D),
                  label: 'Age',
                  value: '19',
                ),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                delay: const Duration(milliseconds: 300),
                child: PressScale(
                  onTap: () => openTelegram(context),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: const Color(0x33229ED9),
                      border: Border.all(color: const Color(0x66229ED9)),
                    ),
                    child: const Row(
                      children: [
                        TelegramLogo(size: 46),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Telegram',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                              SizedBox(height: 2),
                              Text('@YUTA_005',
                                  style: TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 16, color: Colors.white54),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 34),
              const FadeSlideIn(
                delay: Duration(milliseconds: 380),
                child: Center(child: YutaLogo(markSize: 30, fontSize: 13)),
              ),
              const SizedBox(height: 8),
              const FadeSlideIn(
                delay: Duration(milliseconds: 420),
                child: Center(
                  child: Text('Feel every beat',
                      style: TextStyle(
                          color: Colors.white38, letterSpacing: 2, fontSize: 12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _InfoRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white10,
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: color.withAlpha(40),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          Text(value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
