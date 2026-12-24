import 'package:flutter/material.dart';

const appName = 'QORVEX';
const ink = Color(0xFF08061A);
const surface = Color(0xFF17122E);
const violet = Color(0xFF8B2CF5);
const blue = Color(0xFF1D5BFF);
const gold = Color(0xFFFFC53D);
const accents = [violet, blue, gold];

ThemeData buildTheme(Color accent) => ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
          seedColor: accent, brightness: Brightness.dark, surface: ink),
    );

BoxDecoration glass(Color accent) => BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: accent.withAlpha(90)),
    );
