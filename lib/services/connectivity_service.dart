import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Lightweight internet check (no extra plugin needed).
class ConnectivityService extends ChangeNotifier {
  bool online = true;
  bool checked = false;
  Timer? _timer;

  ConnectivityService() {
    check();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => check());
  }

  Future<bool> check() async {
    var ok = false;
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 4));
      ok = result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      ok = false;
    }
    if (!checked || ok != online) {
      checked = true;
      online = ok;
      notifyListeners();
    }
    return ok;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
