import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core.dart';
import '../launcher/menu_settings.dart';
import '../data/store.dart';
import '../launcher/config.dart';
import '../launcher/home_options.dart';
import '../launcher/icon.dart';
import '../launcher/settings_screen.dart';

const channel = MethodChannel('qorvex/apps');

class Apps extends StatefulWidget {
  const Apps({super.key, required this.store, this.onClose});
  final Store store;
  final VoidCallback? onClose;
  @override
  State<Apps> createState() => _AppsState();
}

class _AppsState extends State<Apps> with WidgetsBindingObserver {
  static List<Map> cache = [];
  static double savedOffset = 0;
  List<Map> apps = cache;
  String query = '';
  double offset = 0;
  int tab = 0;
  String? message = 'جاري تحميل التطبيقات...';
  final searchFocus = FocusNode();
  late final ScrollController scroll;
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
    scroll = ScrollController(
        initialScrollOffset: opts.b('drawerRemember') ? savedOffset : 0);
    scroll.addListener(() {
      if (scroll.hasClients) savedOffset = scroll.offset;
    });
    WidgetsBinding.instance.addObserver(this);
    if (apps.isNotEmpty) message = null;
    launcher.apps = apps;
    launcher.addListener(refresh);
    opts.addListener(refresh);
    launcher.load();
    opts.load();
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    launcher.removeListener(refresh);
    opts.removeListener(refresh);
    searchFocus.dispose();
    scroll.dispose();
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

  Widget icon(Map a, double s) {
    final base = opts.d('drawerGlow', 0).clamp(0.0, 22.0);
    if (base == 0) return iconView(a['icon'] as Uint8List, s);
    final mode = opts.n('drawerGlowMode', 0);
    final seed = (a['package'] as String).hashCode % 360;
    return LiveFx(builder: (t) {
      final glow = switch (mode) {
        1 => base * (.45 + .55 * t),
        4 => base * (.3 + .7 * sin(((t + seed / 360) % 1) * pi)),
        _ => base,
      };
      final color = mode == 2
          ? hueColor(t * 360 + seed, .95, .6)
          : hueColor(opts.d('drawerGlowHue', 280), .9, .6);
      return Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(s * .3),
          boxShadow: [
            BoxShadow(color: color, blurRadius: glow, spreadRadius: glow / 4),
            if (opts.b('drawerGlowDouble'))
              BoxShadow(
                  color: color.withAlpha(150),
                  blurRadius: glow * 2.2,
                  spreadRadius: glow / 2),
          ],
        ),
        child: iconView(a['icon'] as Uint8List, s),
      );
    });
  }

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
                  style: TextStyle(
                      fontSize: launcher.labelSize,
                      color: hueColor(opts.d('drawerLabelHue', 0),
                          opts.d('drawerLabelSat', 0),
                          opts.d('drawerLabelLight', 1)))),
            ),
        ]),
      );

  void open(Map a) {
    launcher.record(a['package'] as String);
    channel.invokeMethod('launch', a['package']);
    if (opts.b('drawerAutoClose', true)) {
      if (!opts.b('drawerRemember') && scroll.hasClients) scroll.jumpTo(0);
      widget.onClose?.call();
    }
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

  Widget folderTile(String name) {
    final raw = opts.v['cover:$name'] as String?;
    final global = opts.b('fCover') ? opts.v['fCoverPath'] as String? : null;
    final cover = (raw != null && raw.isNotEmpty)
        ? raw
        : (global != null && global.isNotEmpty ? global : null);
    // Folder size and shape come from the folder settings, not fixed.
    final s = size * opts.d('fIcon', 1).clamp(.7, 1.3);
    final shape = opts.n('fShape', 0);
    final w = shape == 8 ? s * 1.3 : s;
    final h = shape == 8 ? s * .82 : s;
    final r = switch (shape) {
      1 => s / 2,
      2 => s * .32,
      3 => s * .06,
      4 => s * .42,
      5 => s * .22,
      6 => s * .18,
      7 => s * .45,
      8 => s * .14,
      _ => s * .3,
    };
    final bg = opts.b('fMatchWin')
        ? hueColor(opts.d('fWinHue', 260), opts.d('fWinSat', .3),
            opts.d('fWinLight', .2))
        : hueColor(opts.d('fBgHue', 260), opts.d('fBgSat', .35),
            opts.d('fBgLight', .3));
    final inside = byIds(folders[name]!);
    Widget body() {
      if (cover != null) {
        return Image.file(File(cover),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(Icons.folder));
      }
      final look = opts.n('fLook', 0);
      if (look == 3) {
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final a in inside.take(3))
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: icon(a, w * .28)),
        ]);
      }
      if ((look == 1 || look == 2) && inside.isNotEmpty) {
        return Stack(children: [
          for (var i = min(2, inside.length - 1); i >= 0; i--)
            Positioned(
                left: w * .18 + (look == 2 ? (i - 1) * w * .18 : i * w * .1),
                top: h * .18,
                child: Transform.rotate(
                    angle: look == 2 ? (i - 1) * .35 : 0,
                    child: icon(inside[i], s * .55))),
        ]);
      }
      final cols = look == 4 ? 2 : 3;
      return GridView.count(
        crossAxisCount: cols,
        padding: EdgeInsets.all(s * .1),
        mainAxisSpacing: s * .06,
        crossAxisSpacing: s * .06,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final a in inside.take(cols * cols)) icon(a, s * .2),
        ],
      );
    }

    return tile(
      Stack(clipBehavior: Clip.none, children: [
        Container(
          width: w,
          height: h,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: bg.withAlpha((255 * (1 - opts.d('fClear', .25))).round()),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(r),
              topRight: Radius.circular(shape == 7 ? s * .08 : r),
              bottomLeft: Radius.circular(r),
              bottomRight: Radius.circular(r),
            ),
            border: opts.b('fOutline')
                ? Border.all(
                    color: hueColor(opts.d('fAccentHue', 280), .9, .65),
                    width: 2)
                : null,
            boxShadow: [
              if (opts.b('fShadow', true))
                const BoxShadow(
                    color: Colors.black54, blurRadius: 10, offset: Offset(0, 5)),
            ],
          ),
          child: body(),
        ),
        if (opts.b('fBadge', true))
          Positioned(
            top: -6,
            right: -6,
            child: CircleAvatar(
              radius: 11,
              backgroundColor: hueColor(opts.d('fAccentHue', 280), .9, .55),
              child: Text('${inside.length}',
                  style: const TextStyle(fontSize: 11, color: Colors.white)),
            ),
          ),
        if (opts.b('fLock'))
          const Positioned(
            bottom: -6,
            right: -6,
            child: CircleAvatar(
                radius: 11,
                backgroundColor: Colors.black87,
                child: Icon(Icons.lock, size: 12, color: Colors.white)),
          ),
      ]),
      name,
      onTap: () => openFolder(name),
      onLongPress: () => folderMenu(name),
    );
  }

  int useScore(Map a) =>
      (launcher.uses[a['package']] ?? const [0, 0, 0, 0])
          .fold(0, (x, y) => x + y);

  List<Map> get topApps {
    final ids = launcher.uses.keys
        .where((id) => useScore({'package': id}) > 0)
        .toList()
      ..sort((a, b) =>
          useScore({'package': b}).compareTo(useScore({'package': a})));
    return byIds(ids).take(columns).toList();
  }

  SliverGridDelegate get grid => SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns, mainAxisExtent: size + 40);

  Widget drawer(List<Object> items) {
    Widget cell(int i) {
      final it = items[i];
      final child = switch (it) {
        Map a => appTile(a),
        'settings' => settingsTile(
            () => openSettings(context, widget.store), size,
            label: labels),
        String name => folderTile(name),
        _ => const SizedBox(),
      };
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
      final gridView = NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n is OverscrollNotification &&
              n.overscroll < -8 &&
              opts.b('drawerSwipeSearch', true)) {
            searchFocus.requestFocus();
          }
          if (n is ScrollUpdateNotification && launcher.effect != 0) {
            setState(() => offset = n.metrics.pixels);
          }
          return false;
        },
        child: GridView.builder(
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            gridDelegate: grid,
            itemCount: items.length,
            itemBuilder: (_, i) => cell(i)),
      );
      if (!opts.b('drawerFastScroll', true) || query.isNotEmpty) return gridView;
      final letterSet = <String>{};
      for (final it in items) {
        if (it is Map) {
          final n = (it['name'] as String).trim();
          if (n.isNotEmpty) letterSet.add(n[0].toUpperCase());
        }
      }
      final letters = letterSet.toList()..sort();
      return Stack(children: [
        gridView,
        PositionedDirectional(
          end: 2,
          top: 0,
          bottom: 0,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final l in letters)
                GestureDetector(
                  onTap: () {
                    final i = items.indexWhere((it) =>
                        it is Map &&
                        (it['name'] as String).trim().toUpperCase().startsWith(l));
                    if (i >= 0 && scroll.hasClients) {
                      scroll.animateTo((i ~/ columns) * (size + 40),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1, horizontal: 4),
                    child: Text(l,
                        style: const TextStyle(
                            fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ),
            ]),
          ),
        ),
      ]);
    }
    final per = columns * 4;
    final pages = max(1, (items.length / per).ceil());
    final loop = opts.b('drawerLoop');
    return PageView.builder(
      controller: PageController(initialPage: loop ? pages * 500 : 0),
      itemCount: loop ? null : pages,
      itemBuilder: (_, raw) {
        final p = raw % pages;
        return GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: grid,
            itemCount: (items.length - p * per).clamp(0, per),
            itemBuilder: (_, i) => cell(p * per + i));
      },
    );
  }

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
              item(Icons.folder_off, 'إخراج من المجلد', () => change(() {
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

  void folderMenu(String name) {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          ListTile(leading: const Icon(Icons.folder), title: Text(name)),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('تغيير غلاف المجلد'),
            onTap: () async {
              Navigator.pop(c);
              final path =
                  await designChannel.invokeMethod<String>('pickImage');
              if (path != null) await opts.set('cover:$name', path);
            },
          ),
          if ((opts.v['cover:$name'] as String?)?.isNotEmpty ?? false)
            ListTile(
              leading: const Icon(Icons.image_not_supported_outlined),
              title: const Text('إزالة الغلاف'),
              onTap: () {
                Navigator.pop(c);
                opts.set('cover:$name', '');
              },
            ),
          ListTile(
            leading: const Icon(Icons.folder_open),
            title: const Text('فتح المجلد'),
            onTap: () {
              Navigator.pop(c);
              openFolder(name);
            },
          ),
        ]),
      ),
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

  Widget entrance(Widget child) {
    final mode = opts.n('drawerZoom', 0);
    if (mode == 0) return child;
    final power = opts.d('drawerZoomPower', .12).clamp(0.0, .35);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) {
        final left = 1 - t;
        var scale = 1.0, angle = 0.0, opacity = 1.0;
        switch (mode) {
          case 1: scale = 1 - power * left;
          case 2: scale = 1 + power * left;
          case 3: scale = 1 - power * sin(t * pi);
          case 4: angle = power * left;
          case 5: opacity = t; scale = 1 - power * left;
          case 6: scale = 1 - power * sin(left * pi / 2);
        }
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(
              scale: scale, child: Transform.rotate(angle: angle, child: child)),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final searching = query.isNotEmpty;
    final tabsOn = opts.b('drawerTabs', true) && !searching;
    final activeTab = tabsOn ? tab : 0;
    final inFolders = folders.values.expand((l) => l).toSet();
    final shown = apps.where((a) {
      final id = a['package'] as String;
      if (hidden.contains(id)) return false;
      if (searching) {
        return (a['name'] as String).toLowerCase().contains(query.toLowerCase());
      }
      return !inFolders.contains(id);
    }).toList();
    if (!searching && (launcher.sortMode > 0 || activeTab == 2)) {
      shown.sort((a, b) => useScore(b).compareTo(useScore(a)));
    }
    final names = searching ? <String>[] : folders.keys.toList();
    final List<Object> items = switch (activeTab) {
      1 => [...names],
      2 => [...shown.where((a) => useScore(a) > 0)],
      _ => [
          if (!searching) 'settings',
          if (opts.b('drawerFoldersFirst', true)) ...names,
          ...shown,
          if (!opts.b('drawerFoldersFirst', true)) ...names,
        ],
    };
    final docked = launcher.dockOn
        ? byIds(launcher.shownDock).take(launcher.dockMax).toList()
        : <Map>[];
    final place = opts.n('drawerSearch', 0);
    final tint = hueColor(opts.d('drawerHue', 260), opts.d('drawerSat', .5),
        opts.d('drawerLight', .12));
    final search = Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        focusNode: searchFocus,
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
                      builder: (_) => LauncherSettings(store: widget.store)))),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
        ),
      ),
    );
    final top = topApps;

    return ColoredBox(
      color: tint.withAlpha((255 * opts.d('drawerTint', .35)).round()),
      child: Column(children: [
        if (place == 0) search,
        if (tabsOn)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              for (final (i, l) in ['الكل', 'المجلدات', 'الأكثر استخداماً'].indexed)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                      label: Text(l),
                      selected: tab == i,
                      onSelected: (_) => setState(() => tab = i)),
                ),
            ]),
          ),
        if (message != null)
          Padding(padding: const EdgeInsets.all(24), child: Text(message!)),
        if (launcher.topUsed && !searching && activeTab == 0 && top.isNotEmpty)
          SizedBox(
            height: size + 40,
            child: Row(children: [
              for (final a in top) Expanded(child: appTile(a)),
            ]),
          ),
        Expanded(child: entrance(drawer(items))),
        if (place == 1) search,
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
                      onTap: () => open(a),
                      onLongPress: () => menu(a),
                      child: icon(a, 46),
                    ),
                ]),
          ),
      ]),
    );
  }
}
