import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../data/store.dart';
import '../features/shell.dart';
import '../launcher/config.dart';
import 'theme.dart';

const fonts = [('الأساسي', null), ('كلاسيكي', 'serif'), ('آلي', 'monospace')];

class QorvexApp extends StatelessWidget {
  const QorvexApp({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, launcher]),
        builder: (_, __) {
          final base = buildTheme(accents[store.accent]);
          return MaterialApp(
            title: appName,
            debugShowCheckedModeBanner: false,
            theme: base.copyWith(
                textTheme: base.textTheme.apply(fontFamily: fonts[launcher.font].$2)),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            // Dark system navigation bar, so it does not cover the app in white.
            builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle.light.copyWith(
                    systemNavigationBarColor: Colors.transparent,
                    systemNavigationBarContrastEnforced: false,
                    systemNavigationBarIconBrightness: Brightness.light),
                child: child!),
            home: Shell(store: store),
          );
        },
      );
}
