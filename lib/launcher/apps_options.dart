import 'package:flutter/material.dart';
import 'home_options.dart';

const appSorts = ['أبجدي', 'الأكثر استعمالاً', 'الأحدث تثبيتاً', 'الأحدث استعمالاً'];
const appViews = ['شبكة', 'قائمة'];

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

  Widget slide(IconData icon, Color color, String title, String subtitle, String k,
      double def, double min, double max) {
    final x = opts.d(k, def).clamp(min, max);
    return card(icon, color, title, subtitle,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: Colors.white.withAlpha(20), borderRadius: BorderRadius.circular(12)),
          child: Text('${(x * 100).round()}%', style: const TextStyle(fontSize: 13)),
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

  Widget preview() {
    final cols = opts.n('appsCols', 4).clamp(1, 10);
    final list = opts.n('appsView', 0) == 1;
    final iconSize = 46 * opts.d('appsIcon', 1).clamp(.7, 1.3);
    final labelSize = 13 * opts.d('appsLabel', 1).clamp(.6, 1.4);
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
                child: Column(children: [
                  const SizedBox(height: 34),
                  if (opts.b('appsSearch', true))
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
                        Text('ابحث عن تطبيق...', style: TextStyle(color: Colors.white70, fontSize: 16)),
                      ]),
                    ),
                  Expanded(
                    child: list
                        ? ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: 9,
                            itemBuilder: (_, i) {
                              final (icon, color, name) = sampleApps[i % sampleApps.length];
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 7),
                                child: Row(children: [
                                  Container(
                                    width: iconSize,
                                    height: iconSize,
                                    decoration: BoxDecoration(
                                        color: color, borderRadius: BorderRadius.circular(14)),
                                    child: Icon(icon, color: Colors.white, size: iconSize * .55),
                                  ),
                                  const SizedBox(width: 14),
                                  Text(name, style: TextStyle(fontSize: labelSize + 3)),
                                ]),
                              );
                            },
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols, mainAxisExtent: 96),
                            itemCount: cols * 6,
                            itemBuilder: (_, i) {
                              final (icon, color, name) = sampleApps[i % sampleApps.length];
                              return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Container(
                                  width: iconSize,
                                  height: iconSize,
                                  decoration: BoxDecoration(
                                      color: color, borderRadius: BorderRadius.circular(14)),
                                  child: Icon(icon, color: Colors.white, size: iconSize * .55),
                                ),
                                if (opts.b('appsLabelOn', true))
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(3, 5, 3, 0),
                                    child: Text(name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: labelSize)),
                                  ),
                              ]);
                            },
                          ),
                  ),
                  Container(
                      width: 120,
                      height: 5,
                      margin: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Colors.white54, borderRadius: BorderRadius.circular(3))),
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
        appBar: AppBar(title: const Text('قائمة التطبيقات')),
        body: ListenableBuilder(
          listenable: opts,
          builder: (context, _) {
            final bg = Theme.of(context).scaffoldBackgroundColor;
            final phoneH = MediaQuery.sizeOf(context).height * 0.52;
            return SafeArea(
              child: Stack(children: [
                Positioned.fill(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, phoneH - 28, 12, 24),
                    children: [
                      pick(Icons.view_column, const Color(0xFF0EA5A4), 'أعمدة القائمة',
                          'عدد التطبيقات في الصف الواحد، من 1 إلى 10',
                          [for (var i = 1; i <= 10; i++) '$i'],
                          opts.n('appsCols', 4).clamp(1, 10) - 1,
                          (i) => opts.set('appsCols', i + 1)),
                      pick(Icons.grid_view, const Color(0xFF8B2CF5), 'طريقة العرض',
                          'شبكة رموز ولا قائمة أسماء',
                          appViews, opts.n('appsView', 0).clamp(0, 1),
                          (i) => opts.set('appsView', i)),
                      pick(Icons.sort, const Color(0xFF3B82F6), 'ترتيب التطبيقات',
                          'التطبيقات تترتب كيف في القائمة',
                          appSorts, opts.n('appsSort', 0).clamp(0, 3),
                          (i) => opts.set('appsSort', i)),
                      slide(Icons.apps, const Color(0xFFF97316), 'حجم الرمز',
                          'حجم أيقونات التطبيقات في القائمة', 'appsIcon', 1, .7, 1.3),
                      toggle(Icons.label, const Color(0xFF22C55E), 'أسماء التطبيقات',
                          'إظهار الاسم تحت الرمز', 'appsLabelOn', true),
                      slide(Icons.text_fields, const Color(0xFF22C55E), 'حجم الاسم',
                          'حجم خط أسماء التطبيقات', 'appsLabel', 1, .6, 1.4),
                      toggle(Icons.search, const Color(0xFFEC4899), 'شريط البحث',
                          'بحث فوق قائمة التطبيقات', 'appsSearch', true),
                      toggle(Icons.keyboard, const Color(0xFF64748B),
                          'فتح لوحة المفاتيح تلقائياً',
                          'أول ما تفتح القائمة تقدر تكتب', 'appsKeyboard'),
                      toggle(Icons.star, const Color(0xFFF59E0B),
                          'الأكثر استعمالاً في الأعلى',
                          'صف بالتطبيقات البتستعملها كتير', 'appsFrequent'),
                      toggle(Icons.swap_horiz, const Color(0xFF0EA5A4), 'تمرير أفقي',
                          'صفحات يمين وشمال بدل النزول لتحت', 'appsHorizontal'),
                      toggle(Icons.folder, const Color(0xFF8B2CF5),
                          'تنظيم تلقائي في مجلدات',
                          'تجميع التطبيقات حسب نوعها', 'appsAutoFolders'),
                      toggle(Icons.visibility_off, const Color(0xFF1F2937),
                          'إخفاء التطبيقات المخفية من البحث',
                          'المخفي ما يظهر حتى في البحث', 'appsHideFromSearch', true),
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
