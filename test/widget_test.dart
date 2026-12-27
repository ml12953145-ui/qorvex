import 'package:flutter_test/flutter_test.dart';
import 'package:qorvex/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('setup is remembered', () async {
    SharedPreferences.setMockInitialValues({});
    await Store().finishOnboarding();
    final s = Store();
    await s.load();
    expect(s.onboarded, true);
  });
}
