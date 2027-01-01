import 'package:flutter/material.dart';
import '../data/store.dart';
import 'config.dart';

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
