import 'package:flutter/material.dart';

import 'main_shell.dart';
import 'theme.dart';
import 'yuta_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..forward();
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const MainShell(),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final markFade = CurvedAnimation(
        parent: _c, curve: const Interval(0.0, 0.35, curve: Curves.easeOut));
    final markScale = Tween<double>(begin: 0.4, end: 1).animate(CurvedAnimation(
        parent: _c, curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack)));
    final textFade = CurvedAnimation(
        parent: _c, curve: const Interval(0.45, 0.85, curve: Curves.easeOut));
    final textSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _c,
            curve: const Interval(0.45, 0.9, curve: Curves.easeOutCubic)));
    final tagFade = CurvedAnimation(
        parent: _c, curve: const Interval(0.7, 1.0, curve: Curves.easeOut));

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B3D1E), kBg],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeTransition(
                opacity: markFade,
                child: ScaleTransition(
                  scale: markScale,
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, child) => Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(31.2),
                        boxShadow: [
                          BoxShadow(
                            color: kGreen
                                .withAlpha((50 + 70 * _pulse.value).round()),
                            blurRadius: 36 + 30 * _pulse.value,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: child,
                    ),
                    child: const YutaMark(size: 104, glow: false),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              FadeTransition(
                opacity: textFade,
                child: SlideTransition(
                  position: textSlide,
                  child: const YutaWordmark(fontSize: 26),
                ),
              ),
              const SizedBox(height: 10),
              FadeTransition(
                opacity: tagFade,
                child: const Text(
                  'Feel every beat',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
