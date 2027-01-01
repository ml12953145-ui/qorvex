import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'home_options.dart';

const folderLooks = ['شبكة', 'قائمة', 'مروحة', 'خط', 'إعادة اتصال', 'حي'];
const folderShapes = ['تكيفي', 'مستدير', 'مربع دائري', 'مربع مدور', 'زهرة', 'منصة', 'سداسي', 'قطرة'];

class FolderSettingsPage extends StatelessWidget {
  const FolderSettingsPage({super.key});

  Widget card(IconData icon, Color color, String title, String subtitle,
          {Widget? trailing, Widget? child}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B26).withAlpha(220),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withAlpha(18)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.white.withAlpha(150))),
              ])),
              if (trailing != null) trailing,
            ]),
            if (child != null) ...[const SizedBox(height: 12), child],
          ]),
        ),
      );

  Widget chips(List<String> labels, int value, void Function(int) set) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (i, l) in labels.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(label: Text(l), selected: i == value, onSelected: (_) => set(i)),
            ),
        ]),
      );

  Widget pick(IconData icon, Color color, String title, String subtitle,
          List<String> labels, int value, void Function(int) set) =>
      card(icon, color, title, subtitle, child: chips(labels, value, set));

  Widget slide(IconData icon, Color color, String title, String subtitle, String k,
      double def, double min, double max, String Function(double) show) {
    final x = opts.d(k, def).clamp(min, max);
    return card(icon, color, title, subtitle,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withAlpha(20), borderRadius: BorderRadius.circular(12)),
          child: Text(show(x), style: const TextStyle(fontSize: 13)),
        ),
        child: Row(children: [
          const Text('صغير', style: TextStyle(fontSize: 12)),
          Expanded(child: Slider(value: x, min: min, max: max, onChanged: (v) => opts.set(k, v))),
          const Text('كبير', style: TextStyle(fontSize: 12)),
        ]));
  }

  Widget toggle(IconData icon, Color color, String title, String subtitle, String k,
          [bool def = false]) =>
      card(icon, color, title, subtitle,
          trailing: Switch(value: opts.b(k, def), onChanged: (v) => opts.set(k, v)));

  Widget palette(String title, String hueKey, String satKey, String lightKey,
      double hue, double sat, double light) {
    final color = hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), opts.d(lightKey, light));
    Widget bar(String label, String k, double def, double max, List<Color> colors) => Row(children: [
          SizedBox(width: 52, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(child: Stack(alignment: Alignment.center, children: [
            Container(
              height: 14,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  gradient: LinearGradient(colors: colors)),
            ),
            Slider(value: opts.d(k, def).clamp(0.0, max), min: 0, max: max,
                activeColor: Colors.transparent, inactiveColor: Colors.transparent,
                onChanged: (v) => opts.set(k, v)),
          ])),
        ]);
    return card(Icons.color_lens, color, title, 'لوحة ألوان حرة، اختر أي لون',
        trailing: CircleAvatar(radius: 18, backgroundColor: color),
        child: Column(children: [
          bar('اللون', hueKey, hue, 360, [for (var i = 0; i <= 6; i++) hueColor(i * 60.0, 1, .5)]),
          bar('التشبع', satKey, sat, 1,
              [hueColor(opts.d(hueKey, hue), 0, .5), hueColor(opts.d(hueKey, hue), 1, .5)]),
          bar('الإضاءة', lightKey, light, 1,
              [Colors.black, hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), .5), Colors.white]),
        ]));
  }

  String percent(double x) => '${(x * 100).round()}%';

  double shapeRadius(double s) => switch (opts.n('fShape', 0)) {
        1 => s / 2,
        2 => s * .32,
        3 => s * .12,
        4 => s * .42,
        5 => s * .22,
        6 => s * .18,
        7 => s * .45,
        _ => s * .3,
      };

  Widget miniApp(int i, double s) {
    final (icon, color, _) = sampleApps[i % sampleApps.length];
    return Container(
      width: s, height: s,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(s * .3)),
      child: Icon(icon, size: s * .55, color: Colors.white),
    );
  }

  Widget closedFolder(double s) {
    final look = opts.n('fLook', 0);
    final bg = opts.b('fMatchWin')
        ? hueColor(opts.d('fWinHue', 260), opts.d('fWinSat', .3), opts.d('fWinLight', .2))
        : hueColor(opts.d('fBgHue', 260), opts.d('fBgSat', .35), opts.d('fBgLight', .3));
    final cover = opts.b('fCover');
    Widget inside = switch (look) {
      1 => Stack(children: [
          for (var i = 2; i >= 0; i--)
            Positioned(left: i * s * .12, top: i * s * .1, child: miniApp(i, s * .62)),
        ]),
      2 => Stack(children: [
          for (var i = 0; i < 3; i++)
            Positioned(
              left: s * .18 + (i - 1) * s * .2, top: s * .16,
              child: Transform.rotate(angle: (i - 1) * .35, child: miniApp(i, s * .58)),
            ),
        ]),
      3 => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < 3; i++)
            Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: miniApp(i, s * .3)),
        ]),
      4 => Stack(children: [
          Positioned(left: s * .12, top: s * .12, child: miniApp(0, s * .34)),
          Positioned(right: s * .12, top: s * .12, child: miniApp(1, s * .34)),
          Positioned(left: s * .12, bottom: s * .12, child: miniApp(2, s * .34)),
          Positioned(right: s * .12, bottom: s * .12, child: miniApp(3, s * .34)),
          Center(child: CircleAvatar(radius: s * .09, backgroundColor: Colors.white)),
        ]),
      5 => LiveFx(builder: (t) {
          final start = (t * 6).floor();
          return GridView.count(
            crossAxisCount: 2,
            padding: EdgeInsets.all(s * .14),
            mainAxisSpacing: s * .08, crossAxisSpacing: s * .08,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (var i = 0; i < 4; i++) miniApp(start + i, s * .3)],
          );
        }),
      _ => GridView.count(
          crossAxisCount: 3,
          padding: EdgeInsets.all(s * .12),
          mainAxisSpacing: s * .07, crossAxisSpacing: s * .07,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (var i = 0; i < 9; i++) miniApp(i, s * .2)],
        ),
    };
    if (cover) {
      final path = opts.v['fCoverPath'] as String? ?? '';
      inside = path.isEmpty
          ? Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF7B3FF2), Color(0xFFEC4899)]),
              ),
              child: const Center(child: Icon(Icons.photo, color: Colors.white, size: 34)),
            )
          : Image.file(File(path), fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const Center(child: Icon(Icons.broken_image, color: Colors.white)));
    }
    return Stack(clipBehavior: Clip.none, children: [
      Container(
        width: s, height: s,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: bg.withAlpha((255 * (1 - opts.d('fClear', .25))).round()),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(shapeRadius(s)),
            topRight: Radius.circular(opts.n('fShape', 0) == 7 ? s * .08 : shapeRadius(s)),
            bottomLeft: Radius.circular(shapeRadius(s)),
            bottomRight: Radius.circular(shapeRadius(s)),
          ),
          border: opts.b('fOutline')
              ? Border.all(color: hueColor(opts.d('fAccentHue', 280), .9, .65), width: 2)
              : null,
          boxShadow: [
            if (opts.b('fShadow', true))
              const BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 6)),
          ],
        ),
        child: inside,
      ),
      if (opts.b('fBadge', true))
        Positioned(
          top: -6, right: -6,
          child: CircleAvatar(
            radius: 11,
            backgroundColor: hueColor(opts.d('fAccentHue', 280), .9, .55),
            child: const Text('9', style: TextStyle(fontSize: 11, color: Colors.white)),
          ),
        ),
      if (opts.b('fLock'))
        const Positioned(
          bottom: -6, right: -6,
          child: CircleAvatar(radius: 11, backgroundColor: Colors.black87,
              child: Icon(Icons.lock, size: 12, color: Colors.white)),
        ),
    ]);
  }

  Widget preview() {
    final s = 76 * opts.d('fIcon', 1).clamp(.7, 1.3);
    final cols = [3, 3, 4, 5][opts.n('fCols', 0).clamp(0, 3)];
    final win = hueColor(opts.d('fWinHue', 260), opts.d('fWinSat', .3), opts.d('fWinLight', .2));
    final text = hueColor(opts.d('fTextHue', 0), opts.d('fTextSat', 0), opts.d('fTextLight', 1));
    final accent = hueColor(opts.d('fAccentHue', 280), .9, .65);
    final explode = opts.b('fExplode');
    return FittedBox(
      child: SizedBox(
        width: 386, height: 700,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(56),
              border: Border.all(color: const Color(0xFF6E6E7A), width: 4),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(44),
              child: LiveWallpaper(
                child: Column(children: [
                  const SizedBox(height: 34),
                  closedFolder(s),
                  const SizedBox(height: 6),
                  if (opts.b('fLabel', true))
                    Text('أدواتي',
                        style: TextStyle(
                            fontSize: 14 * opts.d('fLabelSize', 1).clamp(.6, 1.4),
                            fontWeight: opts.b('fLabelCond') ? FontWeight.w300 : FontWeight.normal,
                            letterSpacing: opts.b('fLabelCond') ? -0.5 : 0,
                            color: text,
                            shadows: [
                              if (opts.b('fLabelShadow', true))
                                const Shadow(color: Colors.black, blurRadius: 4)
                            ])),
                  if (opts.b('fSwipe', true))
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(Icons.keyboard_arrow_up, size: 18, color: accent),
                    ),
                  const SizedBox(height: 14),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 18),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    decoration: BoxDecoration(
                      color: win.withAlpha((255 * (1 - opts.d('fWinClear', .1))).round()),
                      borderRadius: BorderRadius.circular(opts.d('fRadius', 24)),
                      border: Border.all(color: accent.withAlpha(90)),
                      boxShadow: [
                        if (opts.b('fWinShadow', true))
                          const BoxShadow(color: Colors.black54, blurRadius: 20, offset: Offset(0, 10)),
                      ],
                    ),
                    child: Column(children: [
                      if (opts.b('fShowName', true))
                        Row(children: [
                          Text('أدواتي',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: text)),
                          const Spacer(),
                          if (opts.b('fLock')) Icon(Icons.lock, size: 16, color: accent),
                          const SizedBox(width: 6),
                          Icon(Icons.more_vert, size: 18, color: text),
                        ]),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisExtent: explode ? 96 : 84,
                          mainAxisSpacing: explode ? 14 : 4,
                          crossAxisSpacing: explode ? 14 : 4,
                        ),
                        itemCount: cols * 3,
                        itemBuilder: (_, i) {
                          final (icon, color, name) = sampleApps[i % sampleApps.length];
                          return Column(children: [
                            Container(
                              width: 52, height: 52,
                              decoration: BoxDecoration(
                                  color: color, borderRadius: BorderRadius.circular(16)),
                              child: Icon(icon, size: 28, color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            if (opts.b('fLabel', true))
                              Text(name,
                                  maxLines: opts.b('fOneLine', true) ? 1 : 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 11 * opts.d('fLabelSize', 1).clamp(.6, 1.4),
                                      color: text)),
                          ]);
                        },
                      ),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (var i = 0; i < 2; i++)
                          Container(
                            width: 7, height: 7,
                            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == 0 ? accent : Colors.white38),
                          ),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المجلدات')),
        body: ListenableBuilder(
          listenable: opts,
          builder: (context, _) {
            final bg = Theme.of(context).scaffoldBackgroundColor;
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH + 8, 12, 24),
                    children: [
                      pick(Icons.folder_open, const Color(0xFFF59E0B), 'مظهر أيقونة المجلد',
                          'شبكة، قائمة، مروحة، خط، إعادة اتصال، أو حي يتبدل براهو',
                          folderLooks, opts.n('fLook', 0), (i) => opts.set('fLook', i)),
                      pick(Icons.category, const Color(0xFFEC4899), 'شكل الخلفية',
                          'شكل جسم المجلد من برة',
                          folderShapes, opts.n('fShape', 0), (i) => opts.set('fShape', i)),
                      card(Icons.photo, const Color(0xFF7B3FF2), 'غلاف صورة',
                          'صورة من الاستوديو تبقى وش المجلد، وتظهر طوالي في المعاينة',
                          trailing: Switch(
                              value: opts.b('fCover'),
                              onChanged: (v) => opts.set('fCover', v)),
                          child: Row(children: [
                            Expanded(
                              child: FilledButton.icon(
                                icon: const Icon(Icons.photo_library),
                                label: const Text('اختر صورة'),
                                onPressed: () async {
                                  try {
                                    final path = await const MethodChannel('qorvex/apps')
                                        .invokeMethod<String>('pickImage');
                                    if (path != null) {
                                      await opts.set('fCoverPath', path);
                                      await opts.set('fCover', true);
                                    }
                                  } catch (_) {}
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            IconButton.filledTonal(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                opts.set('fCoverPath', '');
                                opts.set('fCover', false);
                              },
                            ),
                          ])),
                      toggle(Icons.auto_awesome, const Color(0xFF38BDF8), 'لون تلقائي',
                          'لون المجلد من ألوان تطبيقاته', 'fAutoColor', true),
                      palette('لون خلفية المجلد', 'fBgHue', 'fBgSat', 'fBgLight', 260, .35, .3),
                      slide(Icons.opacity, const Color(0xFF38BDF8), 'شفافية المجلد',
                          'قدر شفافية جسم المجلد', 'fClear', .25, 0, 1, percent),
                      toggle(Icons.crop_square, const Color(0xFF8B2CF5), 'خط خارجي',
                          'إطار بلون التمييز حول المجلد', 'fOutline'),
                      toggle(Icons.content_cut, const Color(0xFF64748B), 'قصاصة إلى الخلفية',
                          'الأيقونات مقصوصة على شكل المجلد', 'fClip', true),
                      toggle(Icons.palette, const Color(0xFF0EA5A4), 'مطابقة لون النافذة',
                          'المجلد المقفول بنفس لون نافذته', 'fMatchWin'),
                      slide(Icons.apps, const Color(0xFFF97316), 'حجم الرمز',
                          'حجم أيقونة المجلد', 'fIcon', 1, .7, 1.3, percent),
                      toggle(Icons.fit_screen, const Color(0xFF3B82F6), 'تطابق حجم سطح المكتب',
                          'نفس حجم رموز الشاشة الرئيسية', 'fMatchHome', true),
                      toggle(Icons.label, const Color(0xFF3B82F6), 'التسمية',
                          'اسم المجلد تحت أيقونته', 'fLabel', true),
                      slide(Icons.text_fields, const Color(0xFF3B82F6), 'حجم التسمية',
                          'حجم خط اسم المجلد وتطبيقاته', 'fLabelSize', 1, .6, 1.4, percent),
                      toggle(Icons.compress, const Color(0xFF64748B), 'خط مكثف',
                          'حروف أضيق في التسمية', 'fLabelCond'),
                      toggle(Icons.short_text, const Color(0xFF0EA5A4), 'سطر موحد',
                          'التسمية في سطر واحد', 'fOneLine', true),
                      toggle(Icons.text_format, const Color(0xFF1F2937), 'ظل التسمية',
                          'ظل خلف اسم المجلد', 'fLabelShadow', true),
                      palette('لون سطح النافذة', 'fWinHue', 'fWinSat', 'fWinLight', 260, .3, .2),
                      palette('لون النص', 'fTextHue', 'fTextSat', 'fTextLight', 0, 0, 1),
                      palette('لون التمييز', 'fAccentHue', 'fAccentSat', 'fAccentLight', 280, .9, .65),
                      slide(Icons.opacity, const Color(0xFF38BDF8), 'شفافية النافذة',
                          'قدر شفافية نافذة المجلد المفتوح', 'fWinClear', .1, 0, 1, percent),
                      slide(Icons.rounded_corner, const Color(0xFF8B2CF5), 'استدارة أركان النافذة',
                          'استدارة زوايا نافذة المجلد', 'fRadius', 24, 0, 40,
                          (x) => '${x.round()}dp'),
                      toggle(Icons.layers, const Color(0xFF64748B), 'ظل النافذة',
                          'ظل تحت نافذة المجلد', 'fWinShadow', true),
                      toggle(Icons.layers, const Color(0xFF64748B), 'ظل المجلد',
                          'ظل تحت أيقونة المجلد المقفول', 'fShadow', true),
                      toggle(Icons.title, const Color(0xFF3B82F6), 'إظهار اسم المجلد',
                          'الاسم فوق نافذة المجلد المفتوح', 'fShowName', true),
                      pick(Icons.grid_view, const Color(0xFF0EA5A4), 'شبكة المجلد',
                          'عدد أعمدة التطبيقات داخل المجلد',
                          const ['تلقائي', '3', '4', '5'], opts.n('fCols', 0),
                          (i) => opts.set('fCols', i)),
                      pick(Icons.swap_horiz, const Color(0xFF64748B), 'اتجاه التمرير',
                          'التنقل بين صفحات المجلد',
                          const ['أفقي', 'عمودي'], opts.n('fScroll', 0),
                          (i) => opts.set('fScroll', i)),
                      toggle(Icons.burst_mode, const Color(0xFFEC4899), 'فتح انفجاري',
                          'الأيقونات تتوزع بمسافات واسعة عند الفتح', 'fExplode'),
                      toggle(Icons.swipe_up, const Color(0xFF22C55E), 'سحب لفوق يفتح أول تطبيق',
                          'بدون ما تفتح المجلد كلو', 'fSwipe', true),
                      toggle(Icons.notifications, const Color(0xFFEF4444), 'شارة العدد',
                          'عدد التطبيقات على زاوية المجلد', 'fBadge', true),
                      toggle(Icons.lock, const Color(0xFF1F2937), 'قفل المجلد',
                          'ما بيفتح إلا ببصمتك', 'fLock'),
                      toggle(Icons.sort_by_alpha, const Color(0xFF8B2CF5), 'ترتيب ذكي',
                          'الأكثر استعمالاً يجي أول براهو', 'fSmartSort'),
                    ],
                  ),
                ),
                Positioned(
                  top: 0, left: 0, right: 0, height: phoneH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        colors: [bg, bg, bg.withAlpha(0)],
                        stops: const [0, 0.82, 1],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 26),
                      child: Center(child: preview()),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
