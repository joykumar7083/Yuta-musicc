import 'package:flutter/material.dart';

import 'theme.dart';

/// Path of the YUTA logo image (uploaded PNG).
const String kYutaLogoAsset = 'assets/images/yuta_logo.png';

/// The YUTA logo image, rounded to fit the app's UI.
class YutaMark extends StatelessWidget {
  final double size;
  final bool glow;
  const YutaMark({super.key, this.size = 40, this.glow = true});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.3);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: glow
            ? [BoxShadow(color: kGreen.withAlpha(90), blurRadius: size * 0.5)]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          kYutaLogoAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

/// "YUTA MUSIC" wordmark: heavy white YUTA + light green MUSIC.
class YutaWordmark extends StatelessWidget {
  final double fontSize;
  const YutaWordmark({super.key, this.fontSize = 18});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      const TextSpan(
        children: [
          TextSpan(
            text: 'YUTA',
            style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white),
          ),
          TextSpan(
            text: ' MUSIC',
            style: TextStyle(fontWeight: FontWeight.w300, color: kGreen),
          ),
        ],
      ),
      style: TextStyle(fontSize: fontSize, letterSpacing: fontSize * 0.22),
    );
  }
}

/// Horizontal lockup: logo + wordmark.
class YutaLogo extends StatelessWidget {
  final double markSize;
  final double fontSize;
  const YutaLogo({super.key, this.markSize = 36, this.fontSize = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        YutaMark(size: markSize),
        SizedBox(width: markSize * 0.3),
        YutaWordmark(fontSize: fontSize),
      ],
    );
  }
}
