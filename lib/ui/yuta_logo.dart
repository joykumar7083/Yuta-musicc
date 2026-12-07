import 'package:flutter/material.dart';

import 'theme.dart';

/// The YUTA mark: a bold "Y" on a green gradient squircle.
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
                  color: kGreen.withAlpha(80),
                  blurRadius: size * 0.45,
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
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2EE66B), Color(0xFF0F8F3F)],
      ).createShader(rect);
    canvas.drawRRect(rrect, bg);

    final stroke = Paint()
      ..color = const Color(0xFF07130B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.115
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(s * 0.30, s * 0.27)
      ..lineTo(s * 0.50, s * 0.52)
      ..lineTo(s * 0.70, s * 0.27)
      ..moveTo(s * 0.50, s * 0.52)
      ..lineTo(s * 0.50, s * 0.77);
    canvas.drawPath(path, stroke);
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
