import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core.dart';
import '../launcher/menu_settings.dart';
import '../data/store.dart';
import '../launcher/config.dart';
import '../launcher/icon.dart';
import '../launcher/settings_screen.dart';

const channel = MethodChannel('qorvex/apps');

class Apps extends StatefulWidget {
  const Apps({super.key, required this.store});
  final Store store;
  @override
  State<Apps> createState() => _AppsState();
}

class _AppsState extends State<Apps> with WidgetsBindingObserver {
  static List<Map> cache = [];
  List<Map> apps = cache;
  String query = '';
  double offset = 0;
  String? message = 'جاري تحميل التطبيقات...';
  int get columns => launcher.columns;
  double get size => launcher.size;
  bool get labels => launcher.labels;
  List<String> get dock => launcher.dock;
  List<String> get hidden => launcher.hidden;
  Map<String, List<String>> get folders => launcher.folders;

  void refresh() => setState(() {});

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (apps.isNotEmpty) message = null;
    launcher.apps = apps;
    launcher.addListener(refresh);
    launcher.load();
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    launcher.removeListener(refresh);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh();
      load();
    }
  }

  void change(VoidCallback f) => launcher.change(f);

  Future<void> load() async {
    try {
      final list = await channel.invokeListMethod<Map>('list');
      if (!mounted) return;
      String key(List<Map> l) =>
          l.map((a) => '${a['package']}|${a['name']}').join();
      if (apps.isNotEmpty && key(apps) == key(list ?? [])) return;
      setState(() {
        apps = cache = launcher.apps = list ?? [];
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

  Widget icon(Map a, double s) => iconView(a['icon'] as Uint8List, s);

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
                  style: TextStyle(fontSize: launcher.labelSize)),
            ),
        ]),
      );

  void open(Map a) {
    launcher.record(a['package'] as String);
    channel.invokeMethod('launch', a['package']);
  }

  Widget appTile(Map a, {VoidCallback? before}) => tile(
        icon(a, size),
        a['name'] as String,
        onTap: () {
          before?.call();
          open(a);
        },
        onLongPress: () {
          before?.call();
          menu(a);
        },
      );

  List<Map> get topApps {
    final uses = launcher.uses;
    int total(String id) => (uses[id] ?? const <int>[]).fold(0, (a, b) => a + b);
    final ids = uses.keys.toList()..sort((a, b) => total(b).compareTo(total(a)));
    return byIds(ids).take(columns).toList();
  }

  Widget drawer(int count, Widget Function(int) item) {
    Widget cell(int i) {
      final child = item(i);
      if (launcher.effect == 0 || launcher.horizontal) return child;
      final h = MediaQuery.sizeOf(context).height;
      final center = (i ~/ columns) * (size + 40) + (size + 40) / 2 - offset;
      final d = ((center - h / 2) / h).clamp(-1.0, 1.0);
      return switch (launcher.effect) {
        1 => Transform.translate(
            offset: Offset(d * d * 36 * (i % 2 == 0 ? 1 : -1), 0), child: child),
        2 => Transform.scale(scale: 1 - d.abs() * .28, child: child),
        _ => Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .001)
              ..rotateX(d * .7),
            child: child),
      };
    }

    if (!launcher.horizontal) {
      return NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n is ScrollUpdateNotification) {
            setState(() => offset = n.metrics.pixels);
          }
          return false;
        },
        child: GridView.builder(
            gridDelegate: grid, itemCount: count, itemBuilder: (_, i) => cell(i)),
      );
    }
    final per = columns * 4;
    return PageView.builder(
      itemCount: (count / per).ceil(),
      itemBuilder: (_, p) => GridView.builder(
          gridDelegate: grid,
          itemCount: (count - p * per).clamp(0, per),
          itemBuilder: (_, i) => item(p * per + i)),
    );
  }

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
            else if (byIds(dock).length < launcher.dockMax)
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
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: launcher.folderColumns, mainAxisExtent: 104),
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
    if (!searching && launcher.sortMode > 0) {
      int score(Map a) {
        final u = launcher.uses[a['package']] ?? const [0, 0, 0, 0];
        return launcher.sortMode == 1
            ? u[DateTime.now().hour ~/ 6]
            : u.fold(0, (x, y) => x + y);
      }

      shown.sort((a, b) => score(b).compareTo(score(a)));
    }
    final names = searching ? <String>[] : folders.keys.toList();
    final docked = launcher.dockOn
        ? byIds(launcher.shownDock).take(launcher.dockMax).toList()
        : <Map>[];

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          autofocus: launcher.keyboard,
          onChanged: (v) => setState(() => query = v),
          decoration: InputDecoration(
            hintText: 'ابحث عن تطبيق',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
                tooltip: 'خيارات اللانشر',
                icon: const Icon(Icons.tune),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            LauncherSettings(store: widget.store)))),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
          ),
        ),
      ),
      if (message != null)
        Padding(padding: const EdgeInsets.all(24), child: Text(message!)),
      if (launcher.topUsed && !searching)
        SizedBox(
          height: size + 40,
          child: Row(children: [
            for (final a in topApps) Expanded(child: appTile(a)),
          ]),
        ),
      Expanded(
        child: drawer(names.length + shown.length + (searching ? 0 : 1), (i) {
          if (!searching) {
            if (i == 0) {
              return settingsTile(() => openSettings(context, widget.store), size,
                  label: labels);
            }
            i--;
          }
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
        }),
      ),
      if (docked.isNotEmpty)
        Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
              color: Colors.white10, borderRadius: BorderRadius.circular(24)),
          child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [for (final a in docked)
                  GestureDetector(
                    onTap: () => open(a),
                    onLongPress: () => menu(a),
                    child: icon(a, 46),
                  ),
              ]),
        ),
    ]);
  }
}
