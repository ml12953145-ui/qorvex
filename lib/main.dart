import 'package:flutter/material.dart';
import 'app/app.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store();
  await store.load();
  runApp(QorvexApp(store: store));
}
