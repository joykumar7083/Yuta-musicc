import 'dart:ui';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Stable dark colour derived from any string (used for gradients).
Color colorFor(String seed, {double light = 0.28}) {
  var h = 0;
  for (final c in seed.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return HSLColor.fromAHSL(1, (h % 360).toDouble(), 0.5, light).toColor();
}

/// Frosted glass surface (iOS-style blur).
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double sigma;
  final Color color;
  const Glass({
    super.key,
    required this.child,
    this.radius = 0,
    this.sigma = 24,
    this.color = const Color(0xB3121212),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: ColoredBox(color: color, child: child),
      ),
    );
  }
}

class Art extends StatelessWidget {
  final String url;
  final double size;
  final double radius;
  const Art(this.url, {super.key, this.size = 48, this.radius = 6});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: kSurface,
      child: Icon(Icons.music_note, color: Colors.white38, size: size * 0.5),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? placeholder
          : ColoredBox(
              color: kSurface,
              child: Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                // Smooth fade-in once the cover has loaded.
                frameBuilder: (_, child, frame, wasSync) {
                  if (wasSync) return child;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                    child: child,
                  );
                },
                errorBuilder: (_, __, ___) => placeholder,
              ),
            ),
    );
  }
}
