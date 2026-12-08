import 'package:flutter/material.dart';

import 'theme.dart';

/// The YUTA mark: neon "Y" with sound waves on a dark glass squircle.
class YutaMark extends StatelessWidget {
  final double size;
  final bool glow;
  const YutaMark({super.key, this.size = 40, this.glow = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: kGreen.withAlpha(90),
                  blurRadius: size * 0.5,
                ),
              ]
            : null,
      ),
      child: const CustomPaint(painter: _YutaMarkPainter()),
    );
  }
}

class _YutaMarkPainter extends CustomPainter {
  const _YutaMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.3));

    // Dark glass body
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF16291D), Color(0xFF050806)],
        ).createShader(rect),
    );
    // Soft green light from the top-left corner
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.7, -0.8),
          radius: 1.0,
          colors: [Color(0x401DB954), Color(0x00000000)],
        ).createShader(rect),
    );
    // Thin glass rim
    canvas.drawRRect(
      rrect.deflate(s * 0.012),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.02
        ..color = const Color(0x2EFFFFFF),
    );

    // Neon Y
    final y = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7BFFB0), Color(0xFF1DB954)],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.115
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(s * 0.25, s * 0.27)
      ..lineTo(s * 0.45, s * 0.52)
      ..lineTo(s * 0.65, s * 0.27)
      ..moveTo(s * 0.45, s * 0.52)
      ..lineTo(s * 0.45, s * 0.77);
    canvas.drawPath(path, y);

    // Sound waves
    final wave = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.04;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.77, s * 0.31)
        ..quadraticBezierTo(s * 0.85, s * 0.40, s * 0.77, s * 0.49),
      wave..color = const Color(0xCC2EE66B),
    );
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.83, s * 0.24)
        ..quadraticBezierTo(s * 0.96, s * 0.40, s * 0.83, s * 0.56),
      wave..color = const Color(0x802EE66B),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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

/// Horizontal lockup: mark + wordmark.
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
