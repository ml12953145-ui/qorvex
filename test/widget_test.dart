import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qorvex/app/app.dart';
import 'package:qorvex/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('menu opens the studio', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('qorvex/apps'), (_) async => []);
    await t.pumpWidget(QorvexApp(store: Store()));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.menu));
    await t.pumpAndSettle();
    await t.tap(find.text('Creative Studio'));
    await t.pumpAndSettle();
    expect(find.text('إنشاء تصميم جديد'), findsOneWidget);
  });
}
