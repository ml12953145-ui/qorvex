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
    2 => RoundedRectangleBorder(side: side, borderRadius: r(0.3)),
    3 => RoundedRectangleBorder(side: side, borderRadius: r(0.04)),
    4 => BeveledRectangleBorder(side: side, borderRadius: r(0.28)),
    5 => ContinuousRectangleBorder(side: side, borderRadius: r(0.7)),
    6 => RoundedRectangleBorder(side: side, borderRadius: r(launcher.radius)),
    _ => RoundedRectangleBorder(side: side, borderRadius: r(0.3)),
  };
}

// Applies the chosen icon shape. This is what the preview was missing:
// it only applied the style, so the shape never showed.
Widget shapedIcon(Widget child, double s) {
  if (launcher.shape == 0) return SizedBox(width: s, height: s, child: child);
  return ClipPath(
    clipper: ShapeBorderClipper(shape: iconShape(s, BorderSide.none)),
    child: SizedBox(width: s, height: s, child: child),
  );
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
/// The chosen shape is applied on top of every style.
Widget styledIcon(Widget child, double s, int style, int seed) =>
    shapedIcon(_styledIcon(child, s, style, seed), s);

Widget _styledIcon(Widget child, double s, int style, int seed) {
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

const iconStyles = ['الأصلي', 'زجاجي', 'عضوي ملون', 'طبقات', 'بارز', 'أسود بخط أبيض', 'رمادي'];
const iconShapes = ['الأصلي', 'دائري', 'مستدير', 'مربع', 'مقطوع الزوايا', 'ناعم جداً', 'مخصص'];
const fontNames = ['الافتراضي', 'عريض', 'خفيف'];

class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key});

  static const samples = [
    (Icons.call, Color(0xFF22C55E), 'الهاتف'),
    (Icons.camera_alt, Color(0xFF64748B), 'الكاميرا'),
    (Icons.chat, Color(0xFF25D366), 'الرسائل'),
    (Icons.language, Color(0xFF3B82F6), 'المتصفح'),
    (Icons.music_note, Color(0xFFEF4444), 'الموسيقى'),
    (Icons.photo, Color(0xFFF59E0B), 'الصور'),
    (Icons.map, Color(0xFF10B981), 'الخرائط'),
    (Icons.settings, Color(0xFF6B7280), 'الإعدادات'),
  ];

  Widget title(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Text(text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      );

  Widget chips(List<String> labels, int value, void Function(int) set) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (i, label) in labels.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                  label: Text(label),
                  selected: i == value,
                  onSelected: (_) => set(i)),
            ),
        ]),
      );

  Widget slide(String label, double value, double min, double max,
          void Function(double) set) =>
      Row(children: [
        SizedBox(width: 110, child: Text(label)),
        Expanded(
            child: Slider(value: value, min: min, max: max, onChanged: set)),
      ]);

  Widget colors(int value, void Function(int) set) => Row(children: [
        for (final (i, color) in backdrops.indexed)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: InkWell(
              onTap: () => set(i),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: i == value ? Colors.white : Colors.white24,
                      width: i == value ? 3 : 1),
                ),
                child: i == 0
                    ? const Icon(Icons.block, size: 18, color: Colors.white54)
                    : null,
              ),
            ),
          ),
      ]);

  // Phone template preview: every change below shows here live.
  Widget phonePreview() => Center(
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: Colors.white24, width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF2B3A7A), Color(0xFF101328)],
                ),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Row(children: [
                  Text('9:41', style: TextStyle(fontSize: 12)),
                  Spacer(),
                  Icon(Icons.signal_cellular_alt, size: 14),
                  SizedBox(width: 4),
                  Icon(Icons.wifi, size: 14),
                  SizedBox(width: 4),
                  Icon(Icons.battery_full, size: 16),
                ]),
                const SizedBox(height: 22),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 8,
                  childAspectRatio: .72,
                  children: [
                    for (final (i, (icon, color, name)) in samples.indexed)
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        styledSample(icon, color, launcher.size,
                            launcher.iconStyle, i),
                        if (launcher.labels)
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: launcher.labelSize,
                                    fontWeight: switch (launcher.font) {
                                      1 => FontWeight.bold,
                                      2 => FontWeight.w300,
                                      _ => FontWeight.normal,
                                    })),
                          ),
                      ]),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(140),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Row(children: [
                    Icon(Icons.search, size: 18, color: Colors.white70),
                    SizedBox(width: 8),
                    Text('بحث', style: TextStyle(color: Colors.white70)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الشكل والمظهر')),
        body: ListenableBuilder(
          listenable: launcher,
          builder: (context, _) => SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                phonePreview(),
                title('نمط الأيقونات'),
                chips(iconStyles, launcher.iconStyle,
                    (i) => launcher.change(() => launcher.iconStyle = i)),
                title('شكل الأيقونات'),
                chips(iconShapes, launcher.shape,
                    (i) => launcher.change(() => launcher.shape = i)),
                if (launcher.shape == 6) ...[
                  title('الشكل المخصص'),
                  slide('استدارة الزوايا', launcher.radius, 0, .5,
                      (v) => launcher.change(() => launcher.radius = v)),
                  slide('سمك الإطار', launcher.border, 0, 4,
                      (v) => launcher.change(() => launcher.border = v)),
                  slide('التوهج', launcher.glow, 0, 14,
                      (v) => launcher.change(() => launcher.glow = v)),
                  slide('تصغير الأيقونة', launcher.inset, 0, .2,
                      (v) => launcher.change(() => launcher.inset = v)),
                  title('لون الخلفية'),
                  colors(launcher.backdrop,
                      (i) => launcher.change(() => launcher.backdrop = i)),
                  title('لون الإطار والتوهج'),
                  colors(launcher.borderColor,
                      (i) => launcher.change(() => launcher.borderColor = i)),
                ],
                title('الحجم والخط'),
                slide('حجم الأيقونة', launcher.size, 36, 56,
                    (v) => launcher.change(() => launcher.size = v)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إظهار الأسماء'),
                  value: launcher.labels,
                  onChanged: (v) => launcher.change(() => launcher.labels = v),
                ),
                slide('حجم الاسم', launcher.labelSize, 9, 15,
                    (v) => launcher.change(() => launcher.labelSize = v)),
                chips(fontNames, launcher.font,
                    (i) => launcher.change(() => launcher.font = i)),
              ],
            ),
          ),
        ),
      );
}
