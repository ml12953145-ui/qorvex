import 'package:flutter/material.dart';
import '../data/store.dart';
import '../features/onboarding.dart';
import '../studios/info.dart';
import 'config.dart';
import 'settings_screen.dart';
import 'themes.dart';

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
    final items = <(IconData, Color, String, String, VoidCallback?)>[
      (Icons.settings, Colors.blue, 'إعدادات النظام', 'فتح إعدادات جهازك', () => native.invokeMethod('systemSettings')),
      (Icons.image, Colors.deepOrange, 'خلفية الشاشة', 'صورك أو تدرجات جاهزة', () => tab(6)),
      (Icons.palette, Colors.amber, 'السمات والألوان', 'ثيمات جاهزة', () => push(Themes(store: widget.store))),
      (Icons.phone_android, Colors.purpleAccent, 'الشاشة الرئيسية', 'الأيقونات وشكلها', () => tab(3)),
      (Icons.dock, Colors.lightBlue, 'الشريط السفلي', 'إظهاره وعدد تطبيقاته', () => tab(1)),
      (Icons.apps, Colors.orange, 'درج التطبيقات', 'الأعمدة والأحجام', () => tab(0)),
      (Icons.folder, Colors.teal, 'المجلدات', 'أعمدة المجلد', () => tab(2)),
      (Icons.gesture, Colors.deepPurpleAccent, 'الإيماءات', 'قريباً (السحب لأعلى يفتح التطبيقات)', null),
      (Icons.dashboard, Colors.redAccent, 'موجزك', 'الطقس والأخبار', () => push(Scaffold(appBar: AppBar(), body: const InfoPage()))),
      (Icons.cloud_upload, Colors.lightGreen, 'النسخ الاحتياطي والاستعادة', 'حفظ إعداداتك', () => tab(4)),
      (Icons.info, Colors.blueAccent, 'حول QORVEX', 'معلومات التطبيق', () => showAboutDialog(context: context, applicationName: 'QORVEX')),
      (Icons.restart_alt, Colors.cyan, 'الإعدادات المتقدمة', 'إعادة تعيين', reset),
    ];
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
              hintText: 'البحث في إعدادات المشغل', border: InputBorder.none),
        ),
      ),
      body: ListView(children: [
        for (final (icon, color, title, subtitle, go) in items)
          if ('$title $subtitle'.contains(query))
            ListTile(
              enabled: go != null,
              leading: CircleAvatar(
                  backgroundColor: color.withAlpha(50),
                  child: Icon(icon, color: color)),
              title: Text(title),
              subtitle: Text(subtitle),
              onTap: go,
            ),
      ]),
    );
  }
}
