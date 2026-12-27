import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Store extends ChangeNotifier {
  int accent = 0;
  bool onboarded = true;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    accent = (p.getInt('accent') ?? 0).clamp(0, 2);
    onboarded = p.getBool('setup_v4') ?? false;
  }

  Future<void> finishOnboarding() async {
    onboarded = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('setup_v4', true);
  }

  Future<void> setAccent(int i) async {
    accent = i;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt('accent', i);
  }
}
