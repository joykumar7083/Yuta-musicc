import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

enum ToastType { success, error, info, like }

class _ToastStyle {
  final IconData icon;
  final Color color;
  const _ToastStyle(this.icon, this.color);
}

_ToastStyle _styleFor(ToastType t) {
  switch (t) {
    case ToastType.success:
      return const _ToastStyle(Icons.check_circle_rounded, kGreen);
    case ToastType.error:
      return const _ToastStyle(Icons.error_rounded, Color(0xFFFF5252));
    case ToastType.like:
      return const _ToastStyle(Icons.favorite_rounded, Color(0xFFFF4D8D));
    case ToastType.info:
      return const _ToastStyle(Icons.info_rounded, Color(0xFF64B5F6));
  }
}

int _toastSeq = 0;
VoidCallback? _removeCurrent;

/// Premium glass toast that drops in from the top, auto-dismisses and can be
/// swiped up / tapped away. Only one toast is visible at a time.
void showToast(
  BuildContext context,
  String message, {
  String? title,
  ToastType type = ToastType.info,
  Duration duration = const Duration(milliseconds: 2800),
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _removeCurrent?.call();

  if (type == ToastType.error) {
    HapticFeedback.mediumImpact();
  } else {
    HapticFeedback.lightImpact();
  }

  final seq = ++_toastSeq;
  OverlayEntry? entry;
  void remove() {
    final e = entry;
    if (e == null) return;
    entry = null;
    e.remove();
    if (_toastSeq == seq) _removeCurrent = null;
  }

  final created = OverlayEntry(
    builder: (_) => _ToastView(
      title: title,
      message: message,
      type: type,
      duration: duration,
      onDone: remove,
    ),
  );
  entry = created;
  _removeCurrent = remove;
  overlay.insert(created);
}

class _ToastView extends StatefulWidget {
  final String? title;
  final String message;
  final ToastType type;
  final Duration duration;
  final VoidCallback onDone;
  const _ToastView({
    required this.title,
    required this.message,
    required this.type,
    required this.duration,
    required this.onDone,
  });

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    reverseDuration: const Duration(milliseconds: 260),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInCubic,
  );
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _timer = Timer(widget.duration, _close);
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _timer?.cancel();
    if (mounted) await _c.reverse();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final s = _styleFor(widget.type);
    final title = widget.title;
    return Positioned(
      top: top + 8,
      left: 14,
      right: 14,
      child: AnimatedBuilder(
        animation: _a,
        builder: (_, child) {
          final v = _a.value;
          return Opacity(
            opacity: v.clamp(0.0, 1.0).toDouble(),
            child: Transform.translate(
              offset: Offset(0, (1 - v) * -70),
              child: child,
            ),
          );
        },
        child: Material(
          type: MaterialType.transparency,
          child: GestureDetector(
            onTap: _close,
            onVerticalDragUpdate: (d) {
              if (d.delta.dy < -6) _close();
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x99000000),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 16, 10),
                    decoration: BoxDecoration(
                      color: const Color(0xE61E1E1E),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: s.color.withAlpha(90)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: s.color.withAlpha(36),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(s.icon, color: s.color, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (title != null && title.isNotEmpty)
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  Text(
                                    widget.message,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.25,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 1.0, end: 0.0),
                          duration: widget.duration,
                          builder: (_, v, __) => ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: v,
                              minHeight: 2.5,
                              backgroundColor: Colors.white12,
                              valueColor: AlwaysStoppedAnimation<Color>(s.color),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
