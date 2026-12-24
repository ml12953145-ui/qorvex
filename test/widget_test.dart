import 'package:flutter_test/flutter_test.dart';
import 'package:qorvex/app/app.dart';
import 'package:qorvex/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('project is saved and restored', () async {
    await Store().create('تجربة');
    final s = Store();
    await s.load();
    expect(s.projects.single.name, 'تجربة');
  });

  testWidgets('dashboard opens', (t) async {
    await t.pumpWidget(QorvexApp(store: Store()));
    await t.pumpAndSettle();
    expect(find.text('إنشاء تصميم جديد'), findsOneWidget);
  });
}
