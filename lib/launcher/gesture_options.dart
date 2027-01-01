import 'dart:math';
import 'package:flutter/material.dart';
import 'config.dart';
import 'home_options.dart';

// Gesture settings, Nova style, plus triple tap and diagonal swipes.
const gestureActions = [
  'بدون',
  'درج التطبيقات',
  'البحث',
  'الإعدادات',
  'إظهار التنبيهات',
  'قفل الشاشة',
  'الخلاصة',
  'التطبيقات الأخيرة',
  'معاينات سطح المكتب',
  'صفحة فاضية للتصميم',
  'إخفاء البحث والشريط',
  'الصفحة الافتراضية',
];

class GestureSettingsPage extends StatelessWidget {
  const GestureSettingsPage({super.key});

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
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withAlpha(150))),
                  ])),
              if (trailing != null) trailing,
            ]),
            if (child != null) ...[const SizedBox(height: 12), child],
          ]),
        ),
      );

  Widget section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
        child: Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0EA5A4))),
      );

  Widget toggle(IconData icon, Color color, String title, String subtitle,
          String k,
          [bool def = false]) =>
      card(icon, color, title, subtitle,
          trailing:
              Switch(value: opts.b(k, def), onChanged: (v) => opts.set(k, v)));

  Widget gesture(IconData icon, Color color, String title, String k,
      int def) {
    final value = opts.n(k, def).clamp(0, gestureActions.length - 1);
    return card(icon, color, title, gestureActions[value],
        trailing: IconButton(
          icon: const Icon(Icons.play_circle_outline),
          tooltip: 'تجربة في المعاينة',
          onPressed: () => opts.set('gPreview', k),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (i, label) in gestureActions.indexed)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                    label: Text(label),
                    selected: i == value,
                    onSelected: (_) {
                      opts.set(k, i);
                      opts.set('gPreview', k);
                    }),
              ),
          ]),
        ));
  }

  Widget slide(IconData icon, Color color, String title, String subtitle,
      String k, double def, double min, double max,
      String Function(double) show) {
    final x = opts.d(k, def).clamp(min, max);
    return card(icon, color, title, subtitle,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: Colors.white.withAlpha(20),
              borderRadius: BorderRadius.circular(12)),
          child: Text(show(x), style: const TextStyle(fontSize: 13)),
        ),
        child: Slider(
            value: x, min: min, max: max, onChanged: (v) => opts.set(k, v)));
  }

  (String, IconData, Offset) previewInfo() {
    final k = opts.v['gPreview'] as String? ?? 'gUp';
    return switch (k) {
      'gDown' => ('مرر للأسفل', Icons.arrow_downward, const Offset(0, 1)),
      'gLeft' => ('مرر يساراً', Icons.arrow_back, const Offset(-1, 0)),
      'gRight' => ('مرر يميناً', Icons.arrow_forward, const Offset(1, 0)),
      'gEdgeLeft' => ('من الحافة اليسرى', Icons.arrow_forward, const Offset(1, 0)),
      'gEdgeRight' => ('من الحافة اليمنى', Icons.arrow_back, const Offset(-1, 0)),
      'gDouble' => ('نقرة مزدوجة', Icons.touch_app, Offset.zero),
      'gTriple' => ('نقرة ثلاثية', Icons.touch_app, Offset.zero),
      'gPinchIn' => ('قرصة للداخل', Icons.pinch, Offset.zero),
      'gPinchOut' => ('قرصة للخارج', Icons.open_in_full, Offset.zero),
      'gDiagonal' => ('سحب قطري', Icons.north_east, const Offset(1, -1)),
      'gCorner' => ('سحب من الركن', Icons.north_west, const Offset(-1, -1)),
      _ => ('مرر للأعلى', Icons.arrow_upward, const Offset(0, -1)),
    };
  }

  Widget preview(BuildContext context) {
    Widget button(double top, double height, {required bool left}) =>
        Positioned(
            top: top,
            left: left ? 0 : null,
            right: left ? null : 0,
            child: Container(
                width: 5,
                height: height,
                decoration: BoxDecoration(
                    color: const Color(0xFF5B5B66),
                    borderRadius: BorderRadius.circular(3))));
    final (name, arrow, dir) = previewInfo();
    final k = opts.v['gPreview'] as String? ?? 'gUp';
    final action = gestureActions[opts.n(k, k == 'gUp' ? 1 : 0)
        .clamp(0, gestureActions.length - 1)];
    return FittedBox(
      child: SizedBox(
        width: 386,
        height: 824,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(children: [
            button(170, 56, left: true),
            button(240, 90, left: true),
            button(220, 110, left: false),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(56),
                  border:
                      Border.all(color: const Color(0xFF6E6E7A), width: 4)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(44),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          hueColor(260, .6, .22),
                          hueColor(320, .7, .3),
                        ]),
                  ),
                  child: LiveFx(builder: (t) {
                    final move = Curves.easeInOut.transform(t);
                    return Column(children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(28, 12, 28, 0),
                        child: Stack(alignment: Alignment.center, children: [
                          Row(children: [
                            Text(TimeOfDay.now().format(context),
                                style: const TextStyle(fontSize: 13)),
                            const Spacer(),
                            const Icon(Icons.wifi, size: 15),
                            const SizedBox(width: 6),
                            const Icon(Icons.battery_full, size: 15),
                          ]),
                          const CircleAvatar(
                              radius: 9, backgroundColor: Colors.black),
                        ]),
                      ),
                      Expanded(
                        child: Stack(alignment: Alignment.center, children: [
                          GridView.builder(
                            padding: const EdgeInsets.fromLTRB(8, 28, 8, 0),
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4, mainAxisExtent: 92),
                            itemCount: 16,
                            itemBuilder: (_, i) {
                              final (icon, color, label) =
                                  sampleApps[i % sampleApps.length];
                              return Column(children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                      color: color.withAlpha(190),
                                      borderRadius:
                                          BorderRadius.circular(16)),
                                  child: Icon(icon,
                                      size: 29, color: Colors.white),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Text(label,
                                      style: const TextStyle(fontSize: 11)),
                                ),
                              ]);
                            },
                          ),
                          Transform.translate(
                            offset: dir * (move * 150 - 75),
                            child: Container(
                              width: 86,
                              height: 86,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white
                                    .withAlpha((90 + 90 * sin(t * pi)).round()),
                                border: Border.all(
                                    color: Colors.white, width: 2),
                              ),
                              child: Icon(arrow,
                                  size: 44, color: Colors.white),
                            ),
                          ),
                          Positioned(
                            bottom: 26,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(170),
                                  borderRadius: BorderRadius.circular(20)),
                              child: Text('$name ← $action',
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ]),
                      ),
                      Container(
                          width: 120,
                          height: 5,
                          margin: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: Colors.white54,
                              borderRadius: BorderRadius.circular(3))),
                    ]);
                  }),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإيماءات والمدخلات')),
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
                      section('زر الشاشة الرئيسية'),
                      toggle(Icons.home, const Color(0xFF22C55E),
                          'فقط على الشاشة الافتراضية',
                          'انقر زر الرئيسية مرة للصفحة الافتراضية، ومرة أخرى لتنفيذ الإجراء',
                          'gHomeOnly', true),
                      gesture(Icons.home, const Color(0xFF22C55E),
                          'زر الشاشة الرئيسية', 'gHome', 0),
                      section('الإيماءات'),
                      gesture(Icons.arrow_upward, const Color(0xFF0EA5A4),
                          'مرر للأعلى', 'gUp', 1),
                      gesture(Icons.arrow_downward, const Color(0xFF3B82F6),
                          'مرر للأسفل', 'gDown', 4),
                      gesture(Icons.arrow_back, const Color(0xFF64748B),
                          'مرر يساراً', 'gLeft', 0),
                      gesture(Icons.arrow_forward, const Color(0xFF64748B),
                          'مرر يميناً', 'gRight', 0),
                      gesture(Icons.border_left, const Color(0xFF8B2CF5),
                          'التمرير من الحافة اليسرى', 'gEdgeLeft', 0),
                      gesture(Icons.border_right, const Color(0xFF8B2CF5),
                          'التمرير من الحافة اليمنى', 'gEdgeRight', 0),
                      gesture(Icons.touch_app, const Color(0xFFEC4899),
                          'نقرة مزدوجة', 'gDouble', 0),
                      gesture(Icons.swipe_up, const Color(0xFFEC4899),
                          'نقرة مزدوجة للسحب لأعلى', 'gDoubleUp', 0),
                      gesture(Icons.swipe_down, const Color(0xFFEC4899),
                          'نقرة مزدوجة للسحب لأسفل', 'gDoubleDown', 0),
                      gesture(Icons.fingerprint, const Color(0xFFF97316),
                          'مرر للأعلى بإصبعين', 'gTwoUp', 3),
                      gesture(Icons.fingerprint, const Color(0xFFF97316),
                          'مرر للأسفل بإصبعين', 'gTwoDown', 2),
                      gesture(Icons.pinch, const Color(0xFF0EA5A4),
                          'قرصة للداخل', 'gPinchIn', 8),
                      gesture(Icons.open_in_full, const Color(0xFF0EA5A4),
                          'قرصة للخارج', 'gPinchOut', 7),
                      gesture(Icons.rotate_right, const Color(0xFF64748B),
                          'تدوير بإصبعين', 'gRotate', 0),
                      gesture(Icons.autorenew, const Color(0xFF64748B),
                          'استدارة بإصبعين', 'gCircle', 0),
                      section('أفكارنا المجنونة'),
                      gesture(Icons.touch_app, const Color(0xFFFFC53D),
                          'نقرة ثلاثية', 'gTriple', 9),
                      gesture(Icons.north_east, const Color(0xFFFFC53D),
                          'سحب قطري', 'gDiagonal', 10),
                      gesture(Icons.north_west, const Color(0xFFFFC53D),
                          'سحب من الركن', 'gCorner', 2),
                      gesture(Icons.back_hand, const Color(0xFFEF4444),
                          'ضغط مطول على مكان فاضي', 'gLongEmpty', 3),
                      section('الحساسية وردود الفعل'),
                      slide(Icons.straighten, const Color(0xFF38BDF8),
                          'مسافة السحب', 'قدر السحب قبل تنفيذ الإيماءة',
                          'gDistance', 120, 50, 260, (x) => '${x.round()}'),
                      toggle(Icons.vibration, const Color(0xFF8B2CF5),
                          'ردود الفعل بالاهتزاز', 'اهتزاز خفيف عند تنفيذ الإيماءة',
                          'gVibrate', true),
                      toggle(Icons.visibility, const Color(0xFF22C55E),
                          'إظهار أثر الإصبع', 'خط مضيء يمشي ورا صباعك',
                          'gTrail'),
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
                        child: Center(child: preview(context))),
                  ),
                ),
              ]),
            );
          },
        ),
      );
}
