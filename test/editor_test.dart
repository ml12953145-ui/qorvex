import 'package:flutter_test/flutter_test.dart';
import 'package:qorvex/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('elements are saved and restored', () async {
    SharedPreferences.setMockInitialValues({});
    final a = Store();
    await a.create('t');
    a.projects.single.elements.add(DesignElement('circle', x: 0.5));
    await a.touch(a.projects.single);
    final b = Store();
    await b.load();
    expect(b.projects.single.elements.single.x, 0.5);
  });
}
