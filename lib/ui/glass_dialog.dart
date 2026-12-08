import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

class IosAction {
  final String label;
  final bool primary;
  final bool destructive;
  final VoidCallback? onTap;
  const IosAction(this.label,
      {this.primary = false, this.destructive = false, this.onTap});
}

/// iOS 17 style glass alert: blurred card, icon, stacked buttons, spring-in.
Future<void> showIosDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required List<IosAction> actions,
  bool dismissible = false,
  Color iconColor = kGreen,
}) {
  HapticFeedback.mediumImpact();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'Dialog',
    barrierColor: Colors.black.withAlpha(140),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (ctx, _, __) => _IosDialog(
      icon: icon,
      iconColor: iconColor,
      title: title,
      message: message,
      actions: actions,
    ),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 1.12, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _IosDialog extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final List<IosAction> actions;
  const _IosDialog({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 328),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xE61C1C1E),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
                        child: Column(
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: iconColor.withAlpha(36),
                              ),
                              child: Icon(icon, color: iconColor, size: 31),
                            ),
                            const SizedBox(height: 16),
                            Text(title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text(message,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 13.5,
                                    height: 1.4,
                                    color: Colors.white70)),
                          ],
                        ),
                      ),
                      for (final a in actions) ...[
                        const Divider(
                            height: 0.5, thickness: 0.5, color: Colors.white12),
                        _ActionButton(action: a),
                      ],
                    ],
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

class _ActionButton extends StatelessWidget {
  final IosAction action;
  const _ActionButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final color = action.destructive
        ? const Color(0xFFFF453A)
        : (action.primary ? kGreen : Colors.white);
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pop();
        action.onTap?.call();
      },
      child: SizedBox(
        height: 52,
        width: double.infinity,
        child: Center(
          child: Text(
            action.label,
            style: TextStyle(
              fontSize: 16.5,
              color: color,
              fontWeight: action.primary ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
