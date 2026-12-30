import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'art.dart';
import 'config.dart';

/// 0 = none, -1 = the user's picture, 1.. = these gradients.
const gradients = <List<Color>>[
  [Color(0xFF2B0A57), Color(0xFF07051A)],
  [Color(0xFF0B3D91), Color(0xFF020617)],
  [Color(0xFF7A5200), Color(0xFF120B02)],
  [Color(0xFFB0306A), Color(0xFF1B1040)],
  [Color(0xFF00695C), Color(0xFF021B1A)],
  [Color(0xFFFF7A45), Color(0xFF3B1053)],
  [Color(0xFF06283D), Color(0xFF000000)],
  [Color(0xFF5C6B8A), Color(0xFF1A2233)],
  [Color(0xFF2E2E36), Color(0xFF0B0B0E)],
  [Color(0xFF1A0F3D), Color(0xFF000008)],
  [Color(0xFF9AA2B1), Color(0xFF596070)],
];

LinearGradient gradientOf(List<Color> colors) => LinearGradient(
    begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors);

class Wallpaper extends StatelessWidget {
  const Wallpaper({super.key, required this.child, this.fallback});
  final Widget child;
  final List<Color>? fallback;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: launcher,
        builder: (_, __) {
          final w = launcher.wallpaper;
          Widget back = const SizedBox();
          if (w == -1) {
            back = Image.file(File(launcher.wallPath),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox());
            if (launcher.blur > 0) {
              back = ImageFiltered(
                  imageFilter: ImageFilter.blur(
                      sigmaX: launcher.blur,
                      sigmaY: launcher.blur,
                      tileMode: TileMode.clamp),
                  child: back);
            }
          } else if (w >= 12) {
            back = CustomPaint(painter: ArtPainter(w - 12), size: Size.infinite);
          } else {
            final colors = w > 0 ? gradients[w - 1] : fallback;
            if (colors != null) {
              back = DecoratedBox(
                  decoration: BoxDecoration(gradient: gradientOf(colors)));
            }
          }
          return Stack(fit: StackFit.expand, children: [
            back,
            if (w != 0)
              ColoredBox(
                  color: Colors.black.withAlpha((launcher.dim * 255).round())),
            child,
          ]);
        },
      );
}
