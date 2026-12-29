import 'package:flutter/material.dart';
import '../data/store.dart';
import '../features/onboarding.dart';
import '../studios/info.dart';
import 'config.dart';
import 'settings_screen.dart';
import 'themes.dart';

typedef Item = (IconData, String, String, VoidCallback?);

/// The app settings panel. A null action means the section is not built yet.
class MainSettings extends StatefulWidget {
  const MainSettings({super.key, required this.store});
  final Store store;
  @override
  State<MainSettings> createState() => _MainSettingsState();
}

class _MainSettingsState extends State<MainSettings> {
  String query = '';

  void push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void tab(int i) => push(LauncherSettings(store: widget.store, initialTab: i));

  Widget tile(Item item) {
    final (icon, title, subtitle, go) = item;
    return ListTile(
      enabled: go != null,
      leading: CircleAvatar(child: Icon(icon)),
      title: Text(title),
      subtitle: Text(go == null ? 'قريباً' : subtitle),
      onTap: go,
    );
  }

  void group(String title, List<Item> items) => push(Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: ListView(children: [for (final i in items) tile(i)]))));

  Future<void> reset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إعادة تعيين إعدادات المشغل؟'),
        content: const Text('المجلدات والشريط والمظهر ترجع للوضع الأصلي.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('إعادة')),
        ],
      ),
    );
    if (yes == true) {
      await launcher.restore('{"dock":[],"hidden":[],"folders":{}}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <Item>[
      (Icons.phone_android, 'الشاشة الرئيسية', 'الخلفية والشريط السفلي', () => group('الشاشة الرئيسية', [
            (Icons.image, 'الخلفية', 'صورك أو تدرجات', () => tab(6)),
            (Icons.dock, 'الشريط السفلي', 'إظهاره وعدد تطبيقاته', () => tab(1)),
          ])),
      (Icons.apps, 'قائمة التطبيقات', 'الأعمدة والأحجام والإخفاء', () => tab(0)),
      (Icons.folder, 'المجلدات', 'أعمدة المجلد', () => tab(2)),
      (Icons.search, 'البحث', '', null),
      (Icons.style, 'البطاقة', '', null),
      (Icons.palette, 'الثيمات', 'ثيمات جاهزة', () => push(Themes(store: widget.store))),
      (Icons.brush, 'الشكل والمظهر', 'شكل الأيقونات والألوان', () => tab(3)),
      (Icons.dashboard, 'الخلاصة', 'الطقس والأخبار',
          () => push(Scaffold(appBar: AppBar(), body: const InfoPage()))),
      (Icons.notifications, 'الإشارة', '', null),
      (Icons.cloud_upload, 'النسخ الاحتياطي', 'حفظ واستعادة وإعادة تعيين', () => group('النسخ الاحتياطي', [
            (Icons.save, 'نسخ واستعادة', 'إعدادات المشغل', () => tab(4)),
            (Icons.restart_alt, 'إعادة تعيين', 'الوضع الأصلي', reset),
          ])),
      (Icons.auto_awesome, 'ميزة الإبداع', '', null),
      (Icons.home, 'تحديد الصفحة الرئيسية', 'اختيار المشغل الافتراضي',
          () => native.invokeMethod('homeSettings')),
      (Icons.info, 'معلومات عن البرنامج', 'QORVEX',
          () => showAboutDialog(context: context, applicationName: 'QORVEX')),
      (Icons.support_agent, 'الاتصال بالدعم', '', null),
    ];
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
              hintText: 'البحث في إعدادات التطبيق', border: InputBorder.none),
        ),
      ),
      body: SafeArea(
        child: ListView(children: [
          for (final i in items)
            if ('${i.$2} ${i.$3}'.contains(query)) tile(i),
        ]),
      ),
    );
  }
}
