import 'dart:async';
import 'package:flutter/material.dart';
import '../data/store.dart';
import '../features/onboarding.dart';
import '../studios/info.dart';
import 'config.dart';
import 'dock_options.dart';
import 'folder_options.dart';
import 'home_options.dart';
import 'phone.dart';
import 'search_options.dart';
import 'settings_screen.dart';
import 'themes.dart';
import 'wallpaper.dart';

typedef Item = (IconData, String, VoidCallback?);

void openSettings(BuildContext context, Store store) => Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => Scaffold(
            // Fixed bar, so the back arrow never scrolls away.
            appBar: AppBar(leading: const BackButton(), title: const Text('إعدادات التطبيق')),
            body: SafeArea(
                child: ListView(children: [SettingsSections(store: store)])))));

/// The icon that sits among the apps and opens the settings.
Widget settingsTile(VoidCallback onTap, double size, {bool label = true}) => InkWell(
      onTap: onTap,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * .3),
              gradient: const LinearGradient(colors: [Color(0xFF7B3FF2), Color(0xFF1D5BFF)])),
          child: Icon(Icons.settings, size: size * .6, color: Colors.white),
        ),
        if (label)
          const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('الإعدادات', style: TextStyle(fontSize: 11))),
      ]),
    );

/// The settings screen. A null action is not built yet.
const tints = [
  Colors.blue, Colors.deepOrange, Colors.amber, Colors.purpleAccent, Colors.lightBlue,
  Colors.orange, Colors.teal, Colors.redAccent, Colors.lightGreen, Colors.cyan,
];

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

    // Our own order, by how often a person opens each section.
    // Sections not built yet are null, we build them one by one.
    final sections = <Item>[
      (Icons.phone_android, 'الشاشة الرئيسية', () => push(const HomeSettingsPage())),
      (Icons.apps, 'قائمة التطبيقات', () => tab(0)),
      (Icons.search, 'البحث', () => push(const SearchSettingsPage())),
      (Icons.dock, 'الشريط السفلي', () => push(const DockSettingsPage())),
      (Icons.folder, 'المجلدات', () => push(const FolderSettingsPage())),
      (Icons.palette, 'الشكل والمظهر', null),
      (Icons.format_paint, 'السمات', () => push(Themes(store: store))),
      (Icons.auto_awesome, 'الإبداع', null),
      (Icons.dashboard, 'الخلاصة', () => push(Scaffold(
          appBar: AppBar(title: const Text('الخلاصة')), body: const InfoPage()))),
      (Icons.notifications, 'شارات الإشعارات', null),
      (Icons.gesture, 'الإيماءات', null),
      (Icons.cloud_upload, 'النسخ والاسترجاع', () => page('النسخ والاسترجاع', [
            (Icons.restart_alt, 'إعادة تعيين الإعدادات', reset),
          ])),
      (Icons.home, 'المشغل الافتراضي', () => native.invokeMethod('homeSettings')),
      (Icons.info, 'عن البرنامج',
          () => showAboutDialog(context: context, applicationName: 'QORVEX')),
    ];

    return Column(children: [
      Banners(open: [
        () => push(Themes(store: store)),
        () => page('الخلفية', const []),
        () => page('الشكل والمظهر', const []),
        () => native.invokeMethod('homeSettings'),
      ]),
      for (final (i, (icon, title, go)) in sections.indexed)
        ListTile(
          leading: CircleAvatar(
              radius: 22,
              backgroundColor: tints[i % tints.length].withAlpha(50),
              child: Icon(icon, color: tints[i % tints.length])),
          title: Text(title),
          subtitle: go == null ? const Text('قريباً') : null,
          trailing: const Icon(Icons.chevron_right),
          onTap: go ?? () => page(title, const []),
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
