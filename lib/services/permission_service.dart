import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Android 13+ hides the media notification / lock-screen controls until the
/// user grants POST_NOTIFICATIONS. Returns true when notifications are allowed.
Future<bool> ensureNotificationPermission() async {
  if (kIsWeb || !Platform.isAndroid) return true;
  try {
    var status = await Permission.notification.status;
    if (status.isGranted) return true;
    if (status.isDenied) status = await Permission.notification.request();
    return status.isGranted;
  } catch (_) {
    // Do not report permission as granted if Android permission lookup failed.
    return false;
  }
}

/// True only the first time, so the "notifications are off" hint is not nagging.
Future<bool> consumeNotificationHint() async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('notif_hint_shown') ?? false) return false;
  await prefs.setBool('notif_hint_shown', true);
  return true;
}
