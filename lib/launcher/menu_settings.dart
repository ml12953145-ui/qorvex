import 'dart:async';
import 'package:flutter/material.dart';
import '../data/store.dart';
import '../features/onboarding.dart';
import '../studios/info.dart';
import 'config.dart';
import 'phone.dart';
import 'settings_screen.dart';
import 'themes.dart';
import 'wallpaper.dart';

typedef Item = (IconData, String, VoidCallback?);

/// Settings sections in the side menu. A null action is not built yet.
class SettingsSections extends StatelessWidget {
  const SettingsSections({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    void push(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    void tab(int i) => push(LauncherSettings(store: store, initialTab: i));
    // Every section opens a page, so every one has a back arrow.
    void page(String title, List<Item> items) => push(Builder(
        builder: (c) => Scaffold(
            appBar: AppBar(leading: const BackButton(), title: Text(title)),
            body: SafeArea(
                child: items.isEmpty
                    ? const Center(child: Text('هذا القسم لم يُبنَ بعد'))
                    : ListView(children: [
                        for (final (icon, label, go) in items)
                          ListTile(leading: Icon(icon), title: Text(label), onTap: go),
                      ])))));

    Future<void> reset() async {
      await launcher.restore('{"dock":[],"hidden":[],"folders":{}}');
    }

    final sections = <Item>[
      (Icons.phone_android, 'الشاشة الرئيسية', () => page('الشاشة الرئيسية', [
            (Icons.image, 'الخلفية', () => tab(6)),
            (Icons.dock, 'الشريط السفلي', () => tab(1)),
          ])),
      (Icons.apps, 'قائمة التطبيقات', () => tab(0)),
      (Icons.folder, 'المجلدات', () => tab(2)),
      (Icons.search, 'البحث', null),
      (Icons.style, 'البطاقات', null),
      (Icons.format_paint, 'السمات', () => push(Themes(store: store))),
      (Icons.palette, 'الشكل والمظهر', () => tab(3)),
      (Icons.gesture, 'الإيماءات', null),
      (Icons.dashboard, 'الخلاصة', () => push(Scaffold(
          appBar: AppBar(title: const Text('الخلاصة')), body: const InfoPage()))),
      (Icons.notifications, 'شارات الإشعارات', null),
      (Icons.cloud_upload, 'النسخ والاسترجاع', () => page('النسخ والاسترجاع', [
            (Icons.save, 'نسخ واستعادة', () => tab(4)),
            (Icons.restart_alt, 'إعادة تعيين الإعدادات', reset),
          ])),
      (Icons.auto_awesome, 'الإبداع', null),
      (Icons.home, 'المشغل الافتراضي', () => native.invokeMethod('homeSettings')),
      (Icons.info, 'عن البرنامج',
          () => showAboutDialog(context: context, applicationName: 'QORVEX')),
      (Icons.support_agent, 'الاتصال بالدعم', null),
    ];

    return Column(children: [
      Banners(open: [
        () => push(Themes(store: store)),
        () => tab(6),
        () => tab(3),
        () => native.invokeMethod('homeSettings'),
      ]),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8),
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        children: [
          for (final (icon, title, go) in sections)
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: go ?? () => page(title, const []),
              child: Ink(
                decoration: BoxDecoration(
                    color: Colors.white.withAlpha(go == null ? 10 : 24),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white12)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(icon, size: 20, color: go == null ? Colors.white38 : Colors.white),
                  const SizedBox(height: 4),
                  Text(title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 9.5)),
                ]),
              ),
            ),
        ],
      ),
    ]);
  }
}

/// Four moving cards that take turns.
class Banners extends StatefulWidget {
  const Banners({super.key, required this.open});
  final List<VoidCallback> open;
  @override
  State<Banners> createState() => _BannersState();
}

class _BannersState extends State<Banners> {
  static const cards = [
    ('امنح هاتفك مظهراً جديداً', 'تصفّح السمات', 0),
    ('خلفية تشبهك', 'اختر خلفية', 3),
    ('أيقونات بشكلك', 'غيّر الأشكال', 4),
    ('اجعله مشغلك', 'تعيين افتراضي', 1),
  ];
  final pages = PageController(viewportFraction: .92);
  Timer? timer;
  int current = 0;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!pages.hasClients) return;
      pages.animateToPage((current + 1) % cards.length,
          duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 126,
        child: PageView(
          controller: pages,
          onPageChanged: (i) => current = i,
          children: [
            for (final (i, (title, action, look)) in cards.indexed)
              Container(
                margin: const EdgeInsets.all(4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    gradient: gradientOf(gradients[look]),
                    borderRadius: BorderRadius.circular(24)),
                child: Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                          FilledButton.tonal(onPressed: widget.open[i], child: Text(action)),
                        ]),
                  ),
                  PhoneFrame(
                    colors: gradients[(look + 2) % gradients.length],
                    child: GridView.count(
                        crossAxisCount: 3,
                        padding: const EdgeInsets.all(20),
                        mainAxisSpacing: 20,
                        crossAxisSpacing: 20,
                        children: [
                          for (var n = 0; n < 9; n++)
                            DecoratedBox(
                                decoration: BoxDecoration(
                                    color: Colors.primaries[n + i * 2],
                                    shape: i == 2 ? BoxShape.circle : BoxShape.rectangle)),
                        ]),
                  ),
                ]),
              ),
          ],
        ),
      );
}
