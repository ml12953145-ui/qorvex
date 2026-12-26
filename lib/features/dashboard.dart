import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../data/store.dart';
import '../launcher/settings_screen.dart';
import 'editor.dart';
import '../launcher/themes.dart';
import '../studios/info.dart';
import 'projects.dart';

enum Go { editor, launcher, wallpaper, info, themes, soon }

const groups = [
  ('التصميم', [
    ('الثيمات', Icons.style, Color(0xFFFFB300), Go.themes),
    ('استديو الشاشة', Icons.phone_android, Color(0xFF8B2CF5), Go.editor),
    ('النصوص', Icons.text_fields, Color(0xFF1D5BFF), Go.editor),
    ('الأشكال', Icons.category, Color(0xFF2CB67D), Go.editor),
    ('مكتبة العناصر', Icons.widgets, Color(0xFFEF4565), Go.soon),
    ('الطبقات', Icons.layers, Color(0xFF00B4D8), Go.soon),
    ('الحركة', Icons.auto_awesome_motion, Color(0xFFFF8A00), Go.soon),
  ]),
  ('الاستديوهات', [
    ('الأخبار', Icons.newspaper, Color(0xFFEF4565), Go.info),
    ('الموسيقى', Icons.music_note, Color(0xFFE040FB), Go.soon),
    ('الطقس', Icons.wb_sunny, Color(0xFFFFB300), Go.info),
    ('الفيديو', Icons.movie, Color(0xFF1D5BFF), Go.soon),
    ('الخلفيات', Icons.wallpaper, Color(0xFF2CB67D), Go.wallpaper),
    ('شاشة القفل', Icons.lock, Color(0xFF8B2CF5), Go.soon),
  ]),
  ('المشغل والمزيد', [
    ('الأيقونات', Icons.apps, Color(0xFF00B4D8), Go.launcher),
    ('المجلدات', Icons.folder_special, Color(0xFFFFB300), Go.launcher),
    ('النسخ', Icons.backup, Color(0xFF2CB67D), Go.launcher),
    ('المتجر', Icons.shopping_bag, Color(0xFFFF8A00), Go.soon),
    ('أدوات إضافية', Icons.build, Color(0xFF7C83FD), Go.soon),
  ]),
];

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.store, required this.openProjects});
  final Store store;
  final VoidCallback openProjects;

  void push(BuildContext c, Widget page) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => page));

  Future<void> create(BuildContext context) async {
    final name = await askName(context);
    if (name == null) return;
    await store.create(name);
    if (context.mounted) {
      push(context, Editor(store: store, project: store.projects.first));
    }
  }

  void resume(BuildContext context) {
    if (store.projects.isEmpty) {
      create(context);
    } else {
      push(context, Editor(store: store, project: store.projects.first));
    }
  }

  Widget hero(IconData icon, String title, String subtitle, Color color,
          VoidCallback onTap) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Ink(
            height: 132,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: const [Color(0xFF2A2A33), Color(0xFF141418)]),
            ),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 34),
                  const SizedBox(height: 8),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10)),
                ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(children: [
            hero(Icons.palette, 'استديو الإبداع', 'إنشاء تصميم جديد', violet,
                () => create(context)),
            const SizedBox(width: 8),
            hero(Icons.folder, 'تصميماتي', 'المحفوظة', blue, openProjects),
            const SizedBox(width: 8),
            hero(Icons.edit, 'تعديل مشروع', 'آخر تصميم',
                const Color(0xFFC98A00), () => resume(context)),
          ]),
          for (final (title, items) in groups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white70)),
            ),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 0.72,
              children: [
                for (final (label, icon, color, go) in items)
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (go == Go.editor) {
                        resume(context);
                      } else if (go == Go.launcher) {
                        push(context, LauncherSettings(store: store));
                      } else if (go == Go.themes) {
                        push(context, Themes(store: store));
                      } else if (go == Go.info) {
                        push(
                            context,
                            Scaffold(
                                appBar: AppBar(title: const Text('الأخبار والطقس')),
                                body: const InfoPage()));
                      } else if (go == Go.wallpaper) {
                        push(context,
                            LauncherSettings(store: store, initialTab: 6));
                      } else {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(SnackBar(
                              content: Text('قسم $label لم يُبنَ بعد')));
                      }
                    },
                    child: Column(children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: const Color(0xFF1B1B21),
                          border: Border.all(color: const Color(0xFF34343E)),
                        ),
                        child: Icon(icon,
                            size: 28,
                            color: go == Go.soon
                                ? Colors.white30
                                : const Color(0xFFD6D6DE)),
                      ),
                      const SizedBox(height: 4),
                      Text(label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 11)),
                      if (go == Go.soon)
                        const Text('قريباً',
                            style: TextStyle(fontSize: 9, color: Colors.grey)),
                    ]),
                  ),
              ],
            ),
          ],
        ],
      );
}
