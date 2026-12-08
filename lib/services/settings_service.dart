import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App settings saved on the device.
class SettingsService extends ChangeNotifier {
  String quality = '320kbps';
  bool autoplay = true;
  bool offlineAlert = true;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      quality = p.getString('set_quality') ?? quality;
      autoplay = p.getBool('set_autoplay') ?? autoplay;
      offlineAlert = p.getBool('set_offline_alert') ?? offlineAlert;
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('set_quality', quality);
      await p.setBool('set_autoplay', autoplay);
      await p.setBool('set_offline_alert', offlineAlert);
    } catch (_) {}
  }

  void setQuality(String value) {
    quality = value;
    notifyListeners();
    _save();
  }

  void setAutoplay(bool value) {
    autoplay = value;
    notifyListeners();
    _save();
  }

  void setOfflineAlert(bool value) {
    offlineAlert = value;
    notifyListeners();
    _save();
  }
}
