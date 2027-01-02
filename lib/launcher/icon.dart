import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core.dart';
import 'config.dart';
import 'home_options.dart';
import 'look_studio.dart';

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

// Extra shapes drawn as paths: drop, hexagon, heart, star, flower, crescent.
class _PathShapeClipper extends CustomClipper<Path> {
  _PathShapeClipper(this.shape);
  final int shape;

  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height;
    final c = Offset(w / 2, h / 2);
    final path = Path();
    switch (shape) {
      case 7: // drop
        path.moveTo(w * .5, 0);
        path.quadraticBezierTo(w, h * .55, w * .82, h * .82);
        path.quadraticBezierTo(w * .5, h * 1.05, w * .18, h * .82);
        path.quadraticBezierTo(0, h * .55, w * .5, 0);
      case 8: // hexagon
        for (var i = 0; i < 6; i++) {
          final a = pi / 3 * i - pi / 2;
          final p = c + Offset(cos(a) * w * .5, sin(a) * h * .5);
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
      case 9: // heart
        path.moveTo(w * .5, h * .95);
        path.cubicTo(w * .05, h * .6, 0, h * .32, w * .22, h * .14);
        path.cubicTo(w * .38, h * .02, w * .5, h * .14, w * .5, h * .26);
        path.cubicTo(w * .5, h * .14, w * .62, h * .02, w * .78, h * .14);
        path.cubicTo(w, h * .32, w * .95, h * .6, w * .5, h * .95);
      case 10: // star
        for (var i = 0; i < 10; i++) {
          final a = pi / 5 * i - pi / 2;
          final r = i.isEven ? .5 : .22;
          final p = c + Offset(cos(a) * w * r, sin(a) * h * r);
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
      case 11: // flower
        for (var i = 0; i <= 60; i++) {
          final a = pi * 2 * i / 60;
          final r = .36 + .14 * cos(a * 5);
          final p = c + Offset(cos(a) * w * r, sin(a) * h * r);
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
      default: // crescent
        return Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromLTWH(0, 0, w, h)),
            Path()..addOval(Rect.fromLTWH(w * .34, -h * .08, w * .9, h * .95)));
    }
    return path;
  }

  @override
  bool shouldReclip(_PathShapeClipper old) => old.shape != shape;
}

// Applies the chosen icon shape on top of every style.
Widget shapedIcon(Widget child, double s) {
  if (launcher.shape == 0) return SizedBox(width: s, height: s, child: child);
  if (launcher.shape >= 7) {
    return ClipPath(
      clipper: _PathShapeClipper(launcher.shape),
      child: SizedBox(width: s, height: s, child: child),
    );
  }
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
  if (launcher.shape >= 7) return shapedIcon(image, s);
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
const iconShapes = [
  'الأصلي', 'دائري', 'مستدير', 'مربع', 'مقطوع الزوايا', 'ناعم جداً', 'مخصص',
  'قطرة', 'سداسي', 'قلب', 'نجمة', 'زهرة', 'هلال',
];
const fontNames = ['الافتراضي', 'عريض', 'خفيف'];
const deleteFxNames = [
  'تفتيت تراب', 'انفجار جسيمات', 'احتراق', 'تجميد وتكسير', 'ثقب أسود',
  'دوّامة', 'ذوبان', 'تمزيق ورق', 'بالون', 'برق', 'بدون حركة',
];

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
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, label) in labels.indexed)
            ChoiceChip(
                label: Text(label),
                selected: i == value,
                onSelected: (_) => set(i)),
        ],
      );

  Widget slide(String label, double value, double min, double max,
          void Function(double) set) =>
      Row(children: [
        SizedBox(width: 110, child: Text(label)),
        Expanded(
            child: Slider(value: value, min: min, max: max, onChanged: set)),
      ]);

  Widget toggle(String label, String key, [bool def = false]) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        value: opts.b(key, def),
        onChanged: (v) => opts.set(key, v),
      );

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

  // External icon packs installed on the phone, from the native side.
  Widget iconPacks(BuildContext context) => FutureBuilder<List<dynamic>?>(
        future: designChannel.invokeListMethod<dynamic>('iconPacks'),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('بفتش عن حزم الأيقونات…',
                  style: TextStyle(color: Colors.white54)),
            );
          }
          final packs = snap.data ?? [];
          Future<void> pick(String pkg) async {
            await designChannel.invokeMethod(
                'setIconPack', pkg.isEmpty ? null : pkg);
            await launcher.change(() => launcher.iconPack = pkg);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('اتطبقت الحزمة، اقفل QORVEX وافتحو عشان تتحدث الأيقونات')));
            }
          }

          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ChoiceChip(
                      label: const Text('الأصلية'),
                      selected: launcher.iconPack.isEmpty,
                      onSelected: (_) => pick('')),
                  for (final p in packs)
                    ChoiceChip(
                        label: Text(p['name'] as String),
                        selected: launcher.iconPack == p['package'],
                        onSelected: (_) => pick(p['package'] as String)),
                ]),
                if (packs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                        'ما في حزمة أيقونات مثبتة. نزّل أي Icon Pack من المتجر وحتظهر هنا.',
                        style: TextStyle(color: Colors.white54)),
                  ),
              ]);
        },
      );

  // Phone template preview, same size as the other templates.
  Widget phonePreview() {
    Widget sample(int i, {bool label = true}) {
      final (icon, color, name) = samples[i];
      return Column(mainAxisSize: MainAxisSize.min, children: [
        styledSample(icon, color, 34, launcher.iconStyle, i),
        if (label && launcher.labels)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 9,
                    fontWeight: switch (launcher.font) {
                      1 => FontWeight.bold,
                      2 => FontWeight.w300,
                      _ => FontWeight.normal,
                    })),
          ),
      ]);
    }

    return Center(
      child: Container(
        width: 210,
        height: 430,
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white24, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Container(
            padding: const EdgeInsets.fromLTRB(11, 8, 11, 11),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF2B3A7A), Color(0xFF101328)],
              ),
            ),
            child: Column(children: [
              if (!opts.b('lookHideStatus'))
                const Row(children: [
                  Text('9:41', style: TextStyle(fontSize: 10)),
                  Spacer(),
                  Icon(Icons.signal_cellular_alt, size: 11),
                  SizedBox(width: 3),
                  Icon(Icons.wifi, size: 11),
                  SizedBox(width: 3),
                  Icon(Icons.battery_full, size: 13),
                ]),
              const SizedBox(height: 16),
              const Text('9:41',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              const Text('السبت، 2 يناير',
                  style: TextStyle(fontSize: 10, color: Colors.white70)),
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 4,
                childAspectRatio: .78,
                children: [for (var i = 0; i < 8; i++) sample(i)],
              ),
              const Spacer(),
              if (!opts.b('lookHideSearch'))
                Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(140),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Row(children: [
                    Icon(Icons.search, size: 15, color: Colors.white70),
                    SizedBox(width: 6),
                    Text('بحث',
                        style: TextStyle(fontSize: 11, color: Colors.white70)),
                  ]),
                ),
              const SizedBox(height: 11),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 4; i++) sample(i, label: false)
                ],
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الشكل والمظهر')),
        body: ListenableBuilder(
          listenable: Listenable.merge([launcher, opts]),
          builder: (context, _) => SafeArea(
            child: Stack(children: [
              // Controls scroll behind the fixed phone template.
              ListView(
                padding: const EdgeInsets.fromLTRB(12, 452, 12, 24),
                children: [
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
                  title('الأيقونات الجاهزة والخلفيات'),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.auto_awesome),
                    title: const Text('الأيقونات الجاهزة والخلفيات'),
                    subtitle: const Text('اختار أيقونات جاهزة أو خلفية'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => showLookStudio(context),
                  ),
                  title('حزمة أيقونات خارجية'),
                  iconPacks(context),
                  title('نمط الأيقونات'),
                  chips(iconStyles, launcher.iconStyle,
                      (i) => launcher.change(() => launcher.iconStyle = i)),
                  title('الحجم والخط'),
                  slide('حجم الأيقونة', launcher.size, 36, 56,
                      (v) => launcher.change(() => launcher.size = v)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('إظهار الأسماء'),
                    value: launcher.labels,
                    onChanged: (v) =>
                        launcher.change(() => launcher.labels = v),
                  ),
                  slide('حجم الاسم', launcher.labelSize, 9, 15,
                      (v) => launcher.change(() => launcher.labelSize = v)),
                  chips(fontNames, launcher.font,
                      (i) => launcher.change(() => launcher.font = i)),
                  title('الشاشة الرئيسية'),
                  toggle('إخفاء شريط البحث', 'lookHideSearch'),
                  toggle('إخفاء شريط التنبيهات', 'lookHideStatus'),
                  toggle('شريط تنبيهات شفاف', 'lookStatusClear', true),
                  toggle('شريط تنقل شفاف', 'lookNavClear', true),
                  title('أيقونات شريط التنبيهات'),
                  chips(const ['تلقائي', 'غامقة', 'فاتحة'],
                      opts.n('lookDarkIcons', 0),
                      (i) => opts.set('lookDarkIcons', i)),
                  title('حذف تطبيق من الشاشة الرئيسية'),
                  chips(deleteFxNames, opts.n('homeDeleteFx', 0),
                      (i) => opts.set('homeDeleteFx', i)),
                  slide('قوة الحركة', opts.d('homeDeletePower', 1), .4, 2,
                      (v) => opts.set('homeDeletePower', v)),
                  toggle('إظهار تراجع بعد الحذف', 'lookUndo', true),
                ],
              ),
              // Fixed template, same size as the others,
              // controls pass behind it.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.only(top: 8, bottom: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Theme.of(context).scaffoldBackgroundColor,
                        Theme.of(context)
                            .scaffoldBackgroundColor
                            .withAlpha(235),
                        Theme.of(context)
                            .scaffoldBackgroundColor
                            .withAlpha(0),
                      ],
                      stops: const [0, .92, 1],
                    ),
                  ),
                  child: SizedBox(
                    height: 430,
                    child: FittedBox(child: phonePreview()),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}
