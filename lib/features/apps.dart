import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'projects.dart';

const channel = MethodChannel('qorvex/apps');

class Apps extends StatefulWidget {
  const Apps({super.key});
  @override
  State<Apps> createState() => _AppsState();
}

class _AppsState extends State<Apps> with WidgetsBindingObserver {
  static List<Map> cache = [];
  List<Map> apps = cache;
  String query = '';
  String? message = 'جاري تحميل التطبيقات...';
  int columns = 4;
  double size = 52;
  bool labels = true;
  List<String> dock = [], hidden = [];
  Map<String, List<String>> folders = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (apps.isNotEmpty) message = null;
    restore();
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('launcher');
    if (raw == null || !mounted) return;
    try {
      final j = jsonDecode(raw);
      setState(() {
        columns = j['columns'];
        size = (j['size'] as num).toDouble();
        labels = j['labels'];
        dock = List<String>.from(j['dock']);
        hidden = List<String>.from(j['hidden']);
        folders = {
          for (final e in (j['folders'] as Map).entries)
            e.key as String: List<String>.from(e.value)
        };
      });
    } catch (_) {
      await p.setString('launcher_backup', raw);
    }
  }

  Future<void> change(VoidCallback f) async {
    setState(f);
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'launcher',
        jsonEncode({
          'columns': columns,
          'size': size,
          'labels': labels,
          'dock': dock,
          'hidden': hidden,
          'folders': folders,
        }));
  }

  Future<void> load() async {
    try {
      final list = await channel.invokeListMethod<Map>('list');
      if (!mounted) return;
      String key(List<Map> l) =>
          l.map((a) => '${a['package']}|${a['name']}').join();
      if (apps.isNotEmpty && key(apps) == key(list ?? [])) return;
      setState(() {
        apps = cache = list ?? [];
        message = apps.isEmpty ? 'لم يتم العثور على تطبيقات' : null;
      });
    } catch (_) {
      if (mounted) setState(() => message = 'تعذر قراءة التطبيقات');
    }
  }

  List<Map> byIds(List<String> ids) => [
        for (final id in ids)
          ...apps.where((a) => a['package'] == id && !hidden.contains(id))
      ];

  Widget icon(Map a, double s) => Image.memory(a['icon'] as Uint8List,
      width: s, height: s, gaplessPlayback: true);

  Widget tile(Widget picture, String name,
          {required VoidCallback onTap, required VoidCallback onLongPress}) =>
      InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          picture,
          if (labels)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
              child: Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: RegExp(r'^[A-Za-z0-9]').hasMatch(name)
                      ? TextDirection.ltr
                      : TextDirection.rtl,
                  style: const TextStyle(fontSize: 12)),
            ),
        ]),
      );

  Widget appTile(Map a, {VoidCallback? before}) => tile(
        icon(a, size),
        a['name'] as String,
        onTap: () {
          before?.call();
          channel.invokeMethod('launch', a['package']);
        },
        onLongPress: () {
          before?.call();
          menu(a);
        },
      );

  SliverGridDelegate get grid => SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns, mainAxisExtent: size + 40);

  void menu(Map a) {
    final id = a['package'] as String;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) {
        Widget item(IconData i, String t, VoidCallback f) => ListTile(
            leading: Icon(i),
            title: Text(t),
            onTap: () {
              Navigator.pop(c);
              f();
            });
        final inFolder = folders.values.any((l) => l.contains(id));
        return SafeArea(
          child: ListView(shrinkWrap: true, children: [
            ListTile(leading: icon(a, 36), title: Text(a['name'] as String)),
            if (dock.contains(id))
              item(Icons.remove_circle_outline, 'إزالة من الشريط السفلي',
                  () => change(() => dock.remove(id)))
            else if (byIds(dock).length < 5)
              item(Icons.add_circle_outline, 'إضافة للشريط السفلي',
                  () => change(() => dock.add(id))),
            item(Icons.visibility_off, 'إخفاء التطبيق',
                () => change(() => hidden.add(id))),
            if (inFolder)
              item(
                  Icons.folder_off,
                  'إخراج من المجلد',
                  () => change(() {
                        for (final l in folders.values) {
                          l.remove(id);
                        }
                        folders.removeWhere((_, l) => l.isEmpty);
                      }))
            else ...[
              for (final name in folders.keys)
                item(Icons.folder, 'إضافة إلى «$name»',
                    () => change(() => folders[name]!.add(id))),
              item(Icons.create_new_folder, 'مجلد جديد', () async {
                final n = await askName(context, '', 'اسم المجلد');
                if (n != null) change(() => (folders[n] ??= []).add(id));
              }),
            ],
          ]),
        );
      },
    );
  }

  void openFolder(String name) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(name),
        content: SizedBox(
          width: 320,
          height: 320,
          child: GridView(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, mainAxisExtent: 104),
            children: [
              for (final a in byIds(folders[name] ?? []))
                appTile(a, before: () => Navigator.pop(c)),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.pop(c);
                change(() => folders.remove(name));
              },
              child: const Text('حذف المجلد')),
        ],
      ),
    );
  }

  void options() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(builder: (c, refresh) {
        void apply(VoidCallback f) {
          change(f);
          refresh(() {});
        }

        return SafeArea(
          child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(12),
              children: [
                const Text('عدد الأعمدة'),
                Wrap(spacing: 8, children: [
                  for (final n in [3, 4, 5, 6])
                    ChoiceChip(
                        label: Text('$n'),
                        selected: columns == n,
                        onSelected: (_) => apply(() => columns = n)),
                ]),
                const Text('حجم الأيقونات'),
                Slider(
                    min: 36,
                    max: 56,
                    value: size.clamp(36.0, 56.0),
                    onChanged: (v) => apply(() => size = v)),
                SwitchListTile(
                    title: const Text('إظهار أسماء التطبيقات'),
                    value: labels,
                    onChanged: (v) => apply(() => labels = v)),
                ListTile(
                    leading: const Icon(Icons.home),
                    title: const Text('تعيين كشاشة رئيسية'),
                    onTap: () => channel.invokeMethod('homeSettings')),
                if (hidden.isNotEmpty) const Text('التطبيقات المخفية'),
                for (final a in apps.where((a) => hidden.contains(a['package'])))
                  ListTile(
                    leading: icon(a, 32),
                    title: Text(a['name'] as String),
                    trailing: const Icon(Icons.visibility),
                    onTap: () => apply(() => hidden.remove(a['package'])),
                  ),
              ]),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searching = query.isNotEmpty;
    final inFolders = folders.values.expand((l) => l).toSet();
    final shown = apps.where((a) {
      final id = a['package'] as String;
      if (hidden.contains(id)) return false;
      if (!searching) return !inFolders.contains(id);
      return (a['name'] as String).toLowerCase().contains(query.toLowerCase());
    }).toList();
    final names = searching ? <String>[] : folders.keys.toList();
    final docked = byIds(dock);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: InputDecoration(
            hintText: 'ابحث عن تطبيق',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
                tooltip: 'خيارات اللانشر',
                icon: const Icon(Icons.tune),
                onPressed: options),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
          ),
        ),
      ),
      if (message != null)
        Padding(padding: const EdgeInsets.all(24), child: Text(message!)),
      Expanded(
        child: GridView.builder(
          gridDelegate: grid,
          itemCount: names.length + shown.length,
          itemBuilder: (_, i) {
            if (i >= names.length) return appTile(shown[i - names.length]);
            final name = names[i];
            return tile(
              Container(
                width: size,
                height: size,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(14)),
                child: Wrap(spacing: 2, runSpacing: 2, children: [
                  for (final a in byIds(folders[name]!).take(4))
                    icon(a, (size - 10) / 2),
                ]),
              ),
              name,
              onTap: () => openFolder(name),
              onLongPress: () => openFolder(name),
            );
          },
        ),
      ),
      if (docked.isNotEmpty)
        Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
              color: Colors.white10, borderRadius: BorderRadius.circular(24)),
          child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final a in docked)
                  GestureDetector(
                    onTap: () =>
                        channel.invokeMethod('launch', a['package']),
                    onLongPress: () => menu(a),
                    child: icon(a, 46),
                  ),
              ]),
        ),
    ]);
  }
}
