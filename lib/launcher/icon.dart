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
  if (launcher.shape == 0) return image;
  final custom = launcher.shape == 6;
  final width = custom ? launcher.border * s / 52 : 0.0;
  final side = width > 0
      ? BorderSide(color: backdrops[launcher.borderColor], width: width)
      : BorderSide.none;
  return Container(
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
      ],
    ),
    foregroundDecoration: ShapeDecoration(shape: iconShape(s, side)),
    child: ClipPath(
      clipper: ShapeBorderClipper(shape: iconShape(s, BorderSide.none)),
      child: Padding(
          padding: EdgeInsets.all(custom ? s * launcher.inset : 0),
          child: image),
    ),
  );
}
