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

BorderRadius _blob(double s, int seed) {
  final a = s * .5, b = s * .16;
  return switch (seed % 4) {
    0 => BorderRadius.only(
        topLeft: Radius.circular(a), topRight: Radius.circular(b),
        bottomLeft: Radius.circular(b), bottomRight: Radius.circular(a)),
    1 => BorderRadius.only(
        topLeft: Radius.circular(b), topRight: Radius.circular(a),
        bottomLeft: Radius.circular(a), bottomRight: Radius.circular(b)),
    2 => BorderRadius.vertical(
        top: Radius.circular(a), bottom: Radius.circular(b)),
    _ => BorderRadius.horizontal(
        left: Radius.circular(a), right: Radius.circular(b)),
  };
}

const _gray = ColorFilter.matrix([
  .2126, .7152, .0722, 0, 0,
  .2126, .7152, .0722, 0, 0,
  .2126, .7152, .0722, 0, 0,
  0, 0, 0, 1, 0,
]);

const _monoWhite = ColorFilter.matrix([
  -.2126, -.7152, -.0722, 0, 255,
  -.2126, -.7152, -.0722, 0, 255,
  -.2126, -.7152, -.0722, 0, 255,
  0, 0, 0, 1, 0,
]);

/// The strong studio look, shared by real icons and studio samples.
Widget styledIcon(Widget child, double s, int style, int seed) {
  if (style == 0) return SizedBox(width: s, height: s, child: child);
  final r = BorderRadius.circular(s * .28);
  Widget clipped(BorderRadius radius) =>
      ClipRRect(borderRadius: radius, child: SizedBox(width: s, height: s, child: child));

  if (style == 1) {
    return Container(
      width: s, height: s,
      decoration: BoxDecoration(
        borderRadius: r,
        color: Colors.white.withAlpha(46),
        border: Border.all(color: Colors.white.withAlpha(190), width: 1.6),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(140),
            offset: Offset(0, s * .1), blurRadius: s * .18)],
      ),
      child: Stack(fit: StackFit.expand, children: [
        Padding(
          padding: EdgeInsets.all(s * .13),
          child: ClipRRect(borderRadius: BorderRadius.circular(s * .2), child: child),
        ),
        DecoratedBox(decoration: BoxDecoration(
          borderRadius: r,
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Colors.white.withAlpha(120), Colors.transparent, Colors.white.withAlpha(30)],
            stops: const [0, .45, 1],
          ),
        )),
      ]),
    );
  }
  if (style == 2) {
    final blob = _blob(s, seed);
    return Container(
      width: s, height: s,
      padding: EdgeInsets.all(s * .06),
      decoration: BoxDecoration(
        borderRadius: blob,
        gradient: const SweepGradient(colors: [
          Color(0xFF22C55E), Color(0xFF1D5BFF), Color(0xFFEC4899),
          Color(0xFFFFC53D), Color(0xFF22C55E)]),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(130),
            offset: Offset(0, s * .08), blurRadius: s * .14)],
      ),
      child: ClipRRect(borderRadius: blob, child: child),
    );
  }
  if (style == 3) {
    Widget layer(double dx, double dy, Color c) => Transform.translate(
          offset: Offset(dx, dy),
          child: Container(width: s, height: s,
              decoration: BoxDecoration(borderRadius: r, color: c)),
        );
    return SizedBox(
      width: s, height: s,
      child: Stack(clipBehavior: Clip.none, children: [
        layer(s * .14, s * .16, const Color(0xFF17102B)),
        layer(s * .1, s * .12, const Color(0xFF3B1D6E)),
        layer(s * .06, s * .07, const Color(0xFF6D28D9)),
        clipped(r),
        DecoratedBox(decoration: BoxDecoration(
          borderRadius: r,
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Colors.white.withAlpha(80), Colors.transparent]),
        )),
      ]),
    );
  }
  if (style == 5) {
    // Black outline: pure black tile, white line icon, thin white frame.
    return Container(
      width: s, height: s,
      decoration: BoxDecoration(
        borderRadius: r,
        color: Colors.black,
        border: Border.all(color: Colors.white.withAlpha(220), width: 1.4),
      ),
      child: Padding(
        padding: EdgeInsets.all(s * .16),
        child: ColorFiltered(colorFilter: _monoWhite, child: child),
      ),
    );
  }
  if (style == 6) {
    // Grayscale: no colour at all, soft grey frame.
    return Container(
      width: s, height: s,
      decoration: BoxDecoration(
        borderRadius: r,
        color: const Color(0xFF2A2A2E),
        border: Border.all(color: Colors.white.withAlpha(90), width: 1.2),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(130),
            offset: Offset(0, s * .08), blurRadius: s * .14)],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: ColorFiltered(colorFilter: _gray, child: child),
      ),
    );
  }
  // Raised: lifted face on a thick light base, clear even on black.
  return SizedBox(
    width: s, height: s,
    child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
      Transform.translate(
        offset: Offset(0, s * .3),
        child: Container(width: s * .82, height: s * .2,
            decoration: BoxDecoration(
                color: Colors.black.withAlpha(200),
                borderRadius: BorderRadius.circular(s * .2))),
      ),
      Transform.translate(
        offset: Offset(0, s * .13),
        child: Container(width: s, height: s,
            decoration: BoxDecoration(
                borderRadius: r, color: const Color(0xFFB8B2D9))),
      ),
      Transform.translate(
        offset: Offset(0, s * .07),
        child: Container(width: s, height: s,
            decoration: BoxDecoration(
                borderRadius: r, color: const Color(0xFF7C6BD9))),
      ),
      Transform.translate(offset: Offset(0, -s * .03), child: clipped(r)),
    ]),
  );
}

Widget styledSample(IconData icon, Color color, double s, int style, int seed) =>
    styledIcon(
      Container(color: color, child: Icon(icon, color: Colors.white, size: s * .55)),
      s, style, seed);

Widget iconView(Uint8List bytes, double s) {
  final image =
      Image.memory(bytes, width: s, height: s, gaplessPlayback: true, fit: BoxFit.cover);
  final style = launcher.iconStyle;
  if (style != 0) {
    var seed = 0;
    for (var i = 0; i < bytes.length && i < 64; i++) {
      seed += bytes[i];
    }
    return styledIcon(image, s, style, seed);
  }
  if (launcher.shape == 0) return image;
  final custom = launcher.shape == 6;
  final width = custom ? launcher.border * s / 52 : 0.0;
  final side = width > 0
      ? BorderSide(color: backdrops[launcher.borderColor], width: width)
      : BorderSide.none;
  return Container(
    width: s, height: s,
    decoration: ShapeDecoration(
      shape: iconShape(s, BorderSide.none),
      color: custom ? backdrops[launcher.backdrop] : null,
      shadows: [
        if (custom && launcher.glow > 0)
          BoxShadow(color: backdrops[launcher.borderColor].withAlpha(150),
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
