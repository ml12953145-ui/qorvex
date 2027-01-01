import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'config.dart';

const backdrops = [
  Colors.transparent, Colors.white, Colors.black, Color(0xFF8B2CF5),
  Color(0xFF1D5BFF), Color(0xFFFFC53D), Color(0x55FFFFFF),
];

ShapeBorder iconShape(double s, BorderSide side) {
  BorderRadius r(double f) => BorderRadius.circular(s * f);
  return switch (launcher.shape) {
    1 => CircleBorder(side: side),
    3 => RoundedRectangleBorder(side: side, borderRadius: r(0.04)),
    4 => BeveledRectangleBorder(side: side, borderRadius: r(0.28)),
    5 => ContinuousRectangleBorder(side: side, borderRadius: r(0.7)),
    6 => RoundedRectangleBorder(side: side, borderRadius: r(launcher.radius)),
    _ => RoundedRectangleBorder(side: side, borderRadius: r(0.3)),
  };
}

Widget iconView(Uint8List bytes, double s) {
  final image =
      Image.memory(bytes, width: s, height: s, gaplessPlayback: true);
  final style = launcher.iconStyle;
  if (launcher.shape == 0 && style == 0) return image;
  final custom = launcher.shape == 6;
  final width = custom ? launcher.border * s / 52 : 0.0;
  final side = width > 0
      ? BorderSide(color: backdrops[launcher.borderColor], width: width)
      : BorderSide.none;
  Widget core = Container(
    width: s,
    height: s,
    decoration: ShapeDecoration(
      shape: iconShape(s, BorderSide.none),
      color: custom ? backdrops[launcher.backdrop] : null,
      shadows: [
        if (custom && launcher.glow > 0)
          BoxShadow(
              color: backdrops[launcher.borderColor].withAlpha(150),
              blurRadius: launcher.glow),
        if (style == 1)
          BoxShadow(
              color: Colors.black.withAlpha(110),
              offset: Offset(0, s * .06),
              blurRadius: s * .14),
        if (style == 3)
          BoxShadow(
              color: Colors.black.withAlpha(200),
              offset: Offset(s * .09, s * .13),
              blurRadius: 1),
        if (style == 4)
          BoxShadow(
              color: Colors.black.withAlpha(190),
              offset: Offset(0, s * .2),
              blurRadius: s * .28),
      ],
    ),
    foregroundDecoration: ShapeDecoration(shape: iconShape(s, side)),
    child: ClipPath(
      clipper: ShapeBorderClipper(shape: iconShape(s, BorderSide.none)),
      child: Stack(fit: StackFit.expand, children: [
        Padding(
            padding: EdgeInsets.all(custom ? s * launcher.inset : 0),
            child: image),
        if (style == 1 || style == 3)
          DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                Colors.white.withAlpha(90),
                Colors.transparent
              ]))),
      ]),
    ),
  );
  if (style == 2) {
    core = Container(
      padding: EdgeInsets.all(s * .045),
      decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(colors: [
            Color(0xFF22C55E), Color(0xFF1D5BFF), Color(0xFFEC4899),
            Color(0xFFFFC53D), Color(0xFF22C55E)
          ])),
      child: ClipOval(child: core),
    );
  }
  if (style == 3) {
    core = Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, .0015)
        ..rotateX(-.14)
        ..rotateY(.12),
      child: core,
    );
  }
  if (style == 4) core = Transform.scale(scale: .94, child: core);
  return SizedBox(width: s, height: s, child: Center(child: core));
}
