import 'dart:math';
import 'package:flutter/material.dart';
import 'config.dart';
import 'home_options.dart';

const appSorts = ['أبجدي', 'الأكثر استعمالاً', 'ذكي حسب الوقت'];
const appViews = ['شبكة', 'قائمة'];
const appFonts = ['افتراضي', 'مزخرف', 'آلة كاتبة'];
const searchPlaces2 = ['فوق', 'تحت', 'بدون بحث'];
const drawerWallMoves = ['انزلاق حي', 'تنفس لوني', 'موجة قطبية', 'غبار نجمي'];

String? fontFamily(int f) => switch (f) {
      1 => 'serif',
      2 => 'monospace',
      _ => null,
    };

class AppsSettingsPage extends StatelessWidget {
  const AppsSettingsPage({super.key});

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
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.white.withAlpha(150))),
                ]),
              ),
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
              child: ChoiceChip(
                  label: Text(l), selected: i == value, onSelected: (_) => set(i)),
            ),
        ]),
      );

  Widget pick(IconData icon, Color color, String title, String subtitle,
          List<String> labels, int value, void Function(int) set) =>
      card(icon, color, title, subtitle, child: chips(labels, value, set));

  Widget slide(IconData icon, Color color, String title, String subtitle,
      double x, double min, double max, String show, void Function(double) set) {
    final v = x.clamp(min, max);
    return card(icon, color, title, subtitle,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: Colors.white.withAlpha(20), borderRadius: BorderRadius.circular(12)),
          child: Text(show, style: const TextStyle(fontSize: 13)),
        ),
        child: Row(children: [
          const Text('صغير', style: TextStyle(fontSize: 12)),
          Expanded(child: Slider(value: v, min: min, max: max, onChanged: set)),
          const Text('كبير', style: TextStyle(fontSize: 12)),
        ]));
  }

  Widget toggle(IconData icon, Color color, String title, String subtitle,
          bool value, void Function(bool) set) =>
      card(icon, color, title, subtitle,
          trailing: Switch(value: value, onChanged: set));

  Widget palette(String title, String hueKey, String satKey, String lightKey,
      double hue, double sat, double light) {
    final color =
        hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), opts.d(lightKey, light));
    Widget bar(String label, String k, double def, double max,
            List<Color> colors) =>
        Row(children: [
          SizedBox(width: 52, child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(alignment: Alignment.center, children: [
                Container(
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(7),
                      gradient: LinearGradient(colors: colors)),
                ),
                Slider(
                    value: opts.d(k, def).clamp(0.0, max),
                    min: 0,
                    max: max,
                    activeColor: Colors.transparent,
                    inactiveColor: Colors.transparent,
                    onChanged: (v) async {
                      await opts.set(k, v);
                      if (k == hueKey && opts.d(satKey, sat) < .05) {
                        await opts.set(satKey, .7);
                        if (opts.d(lightKey, light) > .92) {
                          await opts.set(lightKey, .6);
                        }
                      }
                    }),
              ]),
            ),
          ),
        ]);
    return card(Icons.color_lens, color, title, 'لوحة ألوان حرة، اختر أي لون ودرجته',
        trailing: CircleAvatar(radius: 18, backgroundColor: color),
        child: Column(children: [
          bar('اللون', hueKey, hue, 360,
              [for (var i = 0; i <= 6; i++) hueColor(i * 60.0, 1, .5)]),
          bar('التشبع', satKey, sat, 1, [
            hueColor(opts.d(hueKey, hue), 0, .5),
            hueColor(opts.d(hueKey, hue), 1, .5),
          ]),
          bar('الإضاءة', lightKey, light, 1, [
            Colors.black,
            hueColor(opts.d(hueKey, hue), opts.d(satKey, sat), .5),
            Colors.white,
          ]),
        ]));
  }

  Future<void> applyTemplate(int t) async {
    Future<void> colors(double hue, double sat, double light, double tint,
        double labelHue, double labelSat, double labelLight) async {
      await opts.set('drawerHue', hue);
      await opts.set('drawerSat', sat);
      await opts.set('drawerLight', light);
      await opts.set('drawerTint', tint);
      await opts.set('drawerLabelHue', labelHue);
      await opts.set('drawerLabelSat', labelSat);
      await opts.set('drawerLabelLight', labelLight);
    }

    switch (t) {
      case 0:
        await launcher.change(() {
          launcher.columns = 4; launcher.rows = 5; launcher.view = 0;
          launcher.size = 52; launcher.labelSize = 12;
          launcher.font = 0; launcher.labelBold = false;
          launcher.gapX = 0; launcher.gapY = 0;
        });
        await colors(260, .5, .12, .35, 0, 0, 1);
      case 1:
        await launcher.change(() {
          launcher.columns = 4; launcher.rows = 5; launcher.view = 0;
          launcher.size = 56; launcher.labelSize = 13;
          launcher.font = 0; launcher.labelBold = true;
          launcher.gapX = 6; launcher.gapY = 8;
        });
        await colors(280, .85, .22, .65, 45, .95, .72);
      case 2:
        await launcher.change(() {
          launcher.columns = 5; launcher.rows = 6; launcher.view = 0;
          launcher.size = 48; launcher.labelSize = 11;
          launcher.font = 2; launcher.labelBold = false;
          launcher.gapX = 2; launcher.gapY = 4;
        });
        await colors(0, 0, .04, .85, 0, 0, .92);
      case 3:
        await launcher.change(() {
          launcher.columns = 3; launcher.rows = 4; launcher.view = 1;
          launcher.size = 64; launcher.labelSize = 18;
          launcher.font = 0; launcher.labelBold = true;
          launcher.gapX = 8; launcher.gapY = 16;
        });
        await colors(0, 0, .08, .8, 0, 0, 1);
    }
  }

  Widget templates(BuildContext context) => card(
        Icons.auto_awesome,
        const Color(0xFFF59E0B),
        'قوالب جاهزة',
        'شكل كامل بضغطة واحدة، وبعدها عدّل براحتك',
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, l) in ['بسيط', 'ملون', 'داكن', 'نظر ضعيف'].indexed)
            ActionChip(
              avatar: Icon(
                  [Icons.cleaning_services, Icons.palette, Icons.dark_mode, Icons.visibility][i],
                  size: 18),
              label: Text(l),
              onPressed: () async {
                await applyTemplate(i);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('اتطبق قالب «$l»')));
                }
              },
            ),
        ]),
      );

  Widget preview() {
    final cols = launcher.columns;
    final rows = launcher.rows;
    final list = launcher.view == 1;
    final iconSize = launcher.size;
    final labelColor = hueColor(opts.d('drawerLabelHue', 0),
        opts.d('drawerLabelSat', 0), opts.d('drawerLabelLight', 1));
    final labelStyle = TextStyle(
      fontSize: launcher.labelSize,
      color: labelColor,
      fontFamily: fontFamily(launcher.font),
      fontWeight: launcher.labelBold ? FontWeight.bold : FontWeight.normal,
    );
    Widget sample(int i, double t) {
      final (icon, color, name) = sampleApps[i % sampleApps.length];
      final wave = opts.b('drawerWave')
          ? sin((t + (i % cols) / cols + (i ~/ cols) / rows) * pi * 2) *
              opts.d('drawerWavePower', 6).clamp(0.0, 14.0)
          : 0.0;
      return Transform.translate(
        offset: Offset(0, wave),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration:
                BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: Colors.white, size: iconSize * .55),
          ),
          if (launcher.labels)
            Padding(
              padding: const EdgeInsets.fromLTRB(3, 5, 3, 0),
              child: Text(name,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: labelStyle),
            ),
        ]),
      );
    }

    return FittedBox(
      child: SizedBox(
        width: 386,
        height: 824,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(56),
                border: Border.all(color: const Color(0xFF6E6E7A), width: 4)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(44),
              child: LiveWallpaper(
                child: LiveFx(builder: (t) {
                  final move = opts.b('drawerWall')
                      ? t * opts.d('drawerWallPower', 1).clamp(0.0, 1.0)
                      : 0.0;
                  final mode = opts.n('drawerWallMove', 0);
                  final hueShift = switch (mode) {
                    1 => 70 * move,
                    2 => 150 * move,
                    _ => 0.0,
                  };
                  final tint = hueColor(
                          opts.d('drawerHue', 260) + hueShift,
                          opts.d('drawerSat', .5),
                          opts.d('drawerLight', .12) +
                              (mode == 1 ? .08 * move : 0))
                      .withAlpha((255 * opts.d('drawerTint', .35)).round());
                  return ColoredBox(
                    color: tint,
                    child: Column(children: [
                      const SizedBox(height: 34),
                      if (opts.n('drawerSearch', 0) == 0)
                        Container(
                          height: 52,
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                              color: Colors.white.withAlpha(35),
                              borderRadius: BorderRadius.circular(26)),
                          child: const Row(children: [
                            Icon(Icons.search, color: Colors.white70),
                            SizedBox(width: 10),
                            Text('ابحث عن تطبيق...',
                                style: TextStyle(color: Colors.white70, fontSize: 16)),
                          ]),
                        ),
                      Expanded(
                        child: list
                            ? ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 18),
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: 12,
                                itemBuilder: (_, i) {
                                  final (icon, color, name) =
                                      sampleApps[i % sampleApps.length];
                                  return Padding(
                                    padding: EdgeInsets.symmetric(
                                        vertical: 7 + launcher.gapY / 2),
                                    child: Row(children: [
                                      Container(
                                        width: iconSize,
                                        height: iconSize,
                                        decoration: BoxDecoration(
                                            color: color,
                                            borderRadius: BorderRadius.circular(14)),
                                        child: Icon(icon,
                                            color: Colors.white, size: iconSize * .55),
                                      ),
                                      const SizedBox(width: 14),
                                      Text(name,
                                          style: labelStyle.copyWith(
                                              fontSize: launcher.labelSize + 3)),
                                    ]),
                                  );
                                },
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisExtent:
                                      iconSize + 40 + launcher.gapY,
                                  crossAxisSpacing: launcher.gapX,
                                ),
                                itemCount: cols * rows,
                                itemBuilder: (_, i) => sample(i, t),
                              ),
                      ),
                      if (opts.n('drawerSearch', 0) == 1)
                        Container(
                          height: 52,
                          margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                              color: Colors.white.withAlpha(35),
                              borderRadius: BorderRadius.circular(26)),
                          child: const Row(children: [
                            Icon(Icons.search, color: Colors.white70),
                            SizedBox(width: 10),
                            Text('ابحث عن تطبيق...',
                                style: TextStyle(color: Colors.white70, fontSize: 16)),
                          ]),
                        ),
                      Container(
                          width: 120,
                          height: 5,
                          margin: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: Colors.white54,
                              borderRadius: BorderRadius.circular(3))),
                    ]),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('قائمة التطبيقات')),
        body: ListenableBuilder(
          listenable: Listenable.merge([opts, launcher]),
          builder: (context, _) {
            final bg = Theme.of(context).scaffoldBackgroundColor;
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                    children: [
                      templates(context),
                      toggle(Icons.wallpaper, const Color(0xFF38BDF8),
                          'تحريك خلفية القائمة',
                          'خلفية الدرج حية تتحرك بنفسها',
                          opts.b('drawerWall'),
                          (v) => opts.set('drawerWall', v)),
                      pick(Icons.animation, const Color(0xFF38BDF8),
                          'حركة الخلفية الحية',
                          'انزلاق، تنفس لوني، موجة قطبية، غبار نجمي',
                          drawerWallMoves, opts.n('drawerWallMove', 0),
                          (i) => opts.set('drawerWallMove', i)),
                      slide(Icons.waves, const Color(0xFF0EA5A4), 'قوة حركة الخلفية',
                          'قدر تغير الخلفية أثناء حركتها',
                          opts.d('drawerWallPower', 1), 0, 1,
                          '${(opts.d('drawerWallPower', 1) * 100).round()}%',
                          (v) => opts.set('drawerWallPower', v)),
                      toggle(Icons.waves, const Color(0xFF22C55E),
                          'تموج التطبيقات',
                          'موجة حية تمشي في التطبيقات صف صف',
                          opts.b('drawerWave'),
                          (v) => opts.set('drawerWave', v)),
                      slide(Icons.open_in_full, const Color(0xFF22C55E),
                          'قوة التموج', 'ارتفاع موجة التطبيقات',
                          opts.d('drawerWavePower', 6), 0, 14,
                          '${opts.d('drawerWavePower', 6).round()}',
                          (v) => opts.set('drawerWavePower', v)),
                      toggle(Icons.sync_alt, const Color(0xFF8B2CF5),
                          'تحرك التطبيقات مع الخلفية',
                          'وانت بتمرر، التطبيقات تنزلق عكس الخلفية بعمق',
                          opts.b('drawerFollow'),
                          (v) => opts.set('drawerFollow', v)),
                      pick(Icons.view_column, const Color(0xFF0EA5A4), 'أعمدة القائمة',
                          'عدد التطبيقات في الصف الواحد، من 1 إلى 10',
                          [for (var i = 1; i <= 10; i++) '$i'],
                          launcher.columns - 1,
                          (i) => launcher.change(() => launcher.columns = i + 1)),
                      pick(Icons.view_agenda, const Color(0xFF0EA5A4), 'صفوف القائمة',
                          'عدد الصفوف في الصفحة الواحدة، من 1 إلى 12',
                          [for (var i = 1; i <= 12; i++) '$i'],
                          launcher.rows - 1,
                          (i) => launcher.change(() => launcher.rows = i + 1)),
                      pick(Icons.grid_view, const Color(0xFF8B2CF5), 'طريقة العرض',
                          'شبكة رموز ولا قائمة أسماء',
                          appViews, launcher.view,
                          (i) => launcher.change(() => launcher.view = i)),
                      pick(Icons.sort, const Color(0xFF3B82F6), 'ترتيب التطبيقات',
                          'الذكي بيرتب حسب استعمالك في الوقت ده من اليوم',
                          appSorts, launcher.sortMode,
                          (i) => launcher.change(() => launcher.sortMode = i)),
                      slide(Icons.apps, const Color(0xFFF97316), 'حجم الرمز',
                          'حجم أيقونات التطبيقات في القائمة',
                          launcher.size, 36, 64, '${launcher.size.round()}',
                          (v) => launcher.change(() => launcher.size = v)),
                      slide(Icons.swap_horiz, const Color(0xFF64748B),
                          'المسافة الأفقية', 'بين الأيقونات يمين وشمال',
                          launcher.gapX, 0, 24, '${launcher.gapX.round()}',
                          (v) => launcher.change(() => launcher.gapX = v)),
                      slide(Icons.swap_vert, const Color(0xFF64748B),
                          'المسافة العمودية', 'بين الصفوف فوق وتحت',
                          launcher.gapY, 0, 32, '${launcher.gapY.round()}',
                          (v) => launcher.change(() => launcher.gapY = v)),
                      palette('لون خلفية القائمة', 'drawerHue', 'drawerSat',
                          'drawerLight', 260, .5, .12),
                      slide(Icons.invert_colors, const Color(0xFF64748B),
                          'درجة لون الخلفية', 'قوة ظهور اللون فوق الخلفية',
                          opts.d('drawerTint', .35), 0, 1,
                          '${(opts.d('drawerTint', .35) * 100).round()}%',
                          (v) => opts.set('drawerTint', v)),
                      toggle(Icons.label, const Color(0xFF22C55E), 'أسماء التطبيقات',
                          'إظهار الاسم تحت الرمز', launcher.labels,
                          (v) => launcher.change(() => launcher.labels = v)),
                      slide(Icons.text_fields, const Color(0xFF22C55E), 'حجم الاسم',
                          'حجم خط أسماء التطبيقات',
                          launcher.labelSize, 9, 18, '${launcher.labelSize.round()}',
                          (v) => launcher.change(() => launcher.labelSize = v)),
                      pick(Icons.font_download, const Color(0xFF8B2CF5), 'نوع الخط',
                          'شكل خط أسماء التطبيقات',
                          appFonts, launcher.font,
                          (i) => launcher.change(() => launcher.font = i)),
                      toggle(Icons.format_bold, const Color(0xFF8B2CF5), 'خط عريض',
                          'أسماء التطبيقات بخط تقيل', launcher.labelBold,
                          (v) => launcher.change(() => launcher.labelBold = v)),
                      palette('لون أسماء التطبيقات', 'drawerLabelHue',
                          'drawerLabelSat', 'drawerLabelLight', 0, 0, 1),
                      pick(Icons.search, const Color(0xFFEC4899), 'شريط البحث',
                          'مكانه في القائمة',
                          searchPlaces2, opts.n('drawerSearch', 0).clamp(0, 2),
                          (i) => opts.set('drawerSearch', i)),
                      toggle(Icons.keyboard, const Color(0xFF64748B),
                          'فتح لوحة المفاتيح تلقائياً',
                          'أول ما تفتح القائمة تقدر تكتب', launcher.keyboard,
                          (v) => launcher.change(() => launcher.keyboard = v)),
                      toggle(Icons.star, const Color(0xFFF59E0B),
                          'الأكثر استعمالاً في الأعلى',
                          'صف بالتطبيقات البتستعملها كتير', launcher.topUsed,
                          (v) => launcher.change(() => launcher.topUsed = v)),
                      toggle(Icons.swap_horiz, const Color(0xFF0EA5A4), 'تمرير أفقي',
                          'صفحات يمين وشمال بدل النزول لتحت', launcher.horizontal,
                          (v) => launcher.change(() => launcher.horizontal = v)),
                      toggle(Icons.sort_by_alpha, const Color(0xFF3B82F6),
                          'شريط الحروف الجانبي',
                          'قفز سريع لأي حرف في القائمة',
                          opts.b('drawerFastScroll', true),
                          (v) => opts.set('drawerFastScroll', v)),
                      toggle(Icons.center_focus_strong, const Color(0xFFEF4444),
                          'وضع التركيز',
                          'يخفي الألعاب والتواصل من القائمة مؤقتاً',
                          opts.b('appsFocus'),
                          (v) => opts.set('appsFocus', v)),
                      toggle(Icons.visibility_off, const Color(0xFF1F2937),
                          'إخفاء التطبيقات المخفية من البحث',
                          'المخفي ما يظهر حتى في البحث',
                          opts.b('appsHideFromSearch', true),
                          (v) => opts.set('appsHideFromSearch', v)),
                      card(Icons.timer_off, const Color(0xFFEF4444),
                          'الإخفاء المؤقت',
                          'اضغط مطولاً على أي تطبيق في القائمة واختر: إخفاء ساعة أو يوم، ويرجع براهو'),
                    ],
                  ),
                ),
                Positioned(
                  top: 0, left: 0, right: 0, height: phoneH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [bg, bg, bg.withAlpha(0)],
                          stops: const [0, 0.82, 1]),
                    ),
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 26),
                        child: Center(child: preview())),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
