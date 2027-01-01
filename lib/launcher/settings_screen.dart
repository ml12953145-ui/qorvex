import 'dart:async';
import 'package:flutter/material.dart';
import '../data/store.dart';
import '../features/onboarding.dart';
import '../studios/info.dart';
import 'config.dart';
import 'dock_options.dart';
import 'folder_options.dart';
import 'gesture_options.dart';
import 'home_options.dart';
import 'icon.dart';
import 'phone.dart';
import 'search_options.dart';
import 'themes.dart';
import 'wallpaper.dart';

typedef Item = (IconData, String, VoidCallback?);

void openSettings(BuildContext context, Store store) => Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => Scaffold(
            appBar: AppBar(leading: const BackButton(), title: const Text('إعدادات التطبيق')),
            body: SafeArea(
                child: ListView(children: [SettingsSections(store: store)])))));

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
      (Icons.phone_android, 'الشاشة الرئيسية', () => push(const HomeSettingsPage())),
      (Icons.apps, 'قائمة التطبيقات', () => tab(0)),
      (Icons.search, 'البحث', () => push(const SearchSettingsPage())),
      (Icons.dock, 'الشريط السفلي', () => push(const DockSettingsPage())),
      (Icons.folder, 'المجلدات', () => push(const FolderSettingsPage())),
      (Icons.palette, 'الشكل والمظهر', () => push(const AppearanceSettingsPage())),
      (Icons.format_paint, 'السمات', () => push(Themes(store: store))),
      (Icons.wallpaper, 'الخلفية', () => push(const WallpaperSettingsPage())),
      (Icons.auto_awesome, 'الإبداع', null),
      (Icons.dashboard, 'الخلاصة', () => push(Scaffold(
          appBar: AppBar(title: const Text('الخلاصة')), body: const InfoPage()))),
      (Icons.notifications, 'شارات الإشعارات', null),
      (Icons.gesture, 'الإيماءات', () => push(const GestureSettingsPage())),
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
        () => push(const WallpaperSettingsPage()),
        () => push(const AppearanceSettingsPage()),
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

class LauncherSettings extends StatelessWidget {
  const LauncherSettings({super.key, required this.store, this.initialTab = 0});
  final Store store;
  final int initialTab;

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

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        initialIndex: initialTab.clamp(0, 1),
        child: Scaffold(
          appBar: AppBar(
            title: const Text('قائمة التطبيقات'),
            bottom: const TabBar(tabs: [
              Tab(text: 'الإعدادات'),
              Tab(text: 'المخفية'),
            ]),
          ),
          body: ListenableBuilder(
            listenable: launcher,
            builder: (context, _) => TabBarView(children: [
              SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                  children: [
                    title('أعمدة القائمة'),
                    chips([for (var i = 1; i <= 10; i++) '$i'],
                        launcher.columns - 1,
                        (i) => launcher.change(() => launcher.columns = i + 1)),
                    title('ترتيب التطبيقات'),
                    chips(const ['أبجدي', 'الأكثر استعمالاً', 'الأحدث'],
                        launcher.sortMode,
                        (i) => launcher.change(() => launcher.sortMode = i)),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('فتح لوحة المفاتيح تلقائياً'),
                      value: launcher.keyboard,
                      onChanged: (v) =>
                          launcher.change(() => launcher.keyboard = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('الأكثر استعمالاً في الأعلى'),
                      value: launcher.topUsed,
                      onChanged: (v) =>
                          launcher.change(() => launcher.topUsed = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('تمرير أفقي'),
                      value: launcher.horizontal,
                      onChanged: (v) =>
                          launcher.change(() => launcher.horizontal = v),
                    ),
                    title('تنظيم تلقائي'),
                    FilledButton.tonal(
                      onPressed: () async {
                        final n = await launcher.organize();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(n == 0
                                  ? 'ما في تطبيقات جديدة تتنظم'
                                  : 'اتنظم $n تطبيق في مجلدات')));
                        }
                      },
                      child: const Text('نظّم تطبيقاتي في مجلدات'),
                    ),
                    if (launcher.previous != null)
                      TextButton(
                        onPressed: launcher.undo,
                        child: const Text('تراجع عن التنظيم'),
                      ),
                    TextButton(
                      onPressed: launcher.clearUses,
                      child: const Text('مسح سجل الاستعمال'),
                    ),
                  ],
                ),
              ),
              SafeArea(
                child: launcher.apps.isEmpty
                    ? const Center(child: Text('التطبيقات لسة ما اتحملت'))
                    : ListView(children: [
                        for (final app in launcher.apps)
                          SwitchListTile(
                            title: Text('${app['label'] ?? app['package']}'),
                            subtitle: Text('${app['package']}'),
                            value: launcher.hidden.contains(app['package']),
                            onChanged: (hide) => launcher.change(() {
                              if (hide) {
                                launcher.hidden.add(app['package'] as String);
                              } else {
                                launcher.hidden.remove(app['package']);
                              }
                            }),
                          ),
                      ]),
              ),
            ]),
          ),
        ),
      );
}
