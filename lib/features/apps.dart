import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core.dart';
import '../launcher/menu_settings.dart';
import '../data/store.dart';
import '../launcher/apps_options.dart';
import '../launcher/config.dart';
import '../launcher/folder_cover.dart';
import '../launcher/home_options.dart';
import '../launcher/icon.dart';
import '../launcher/search_options.dart';
import '../launcher/settings_screen.dart';

const channel = MethodChannel('qorvex/apps');
const folderShapeNames = ['تكيفي', 'دائري', 'مربع دائري', 'مربع', 'زهرة', 'منصة', 'سداسي', 'قطرة', 'مستطيل'];
const folderAnimNames = ['بدون', 'تكبير', 'تلاشي', 'انزلاق', 'دوران'];
const folderWaveNames = ['تموّج', 'نبض', 'تأرجح', 'قفز', 'طفو', 'هزّة', 'دوران خفيف', 'جيلي'];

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
  String? openName;
  final unlocked = <String>{};
  String? message = 'جاري تحميل التطبيقات...';
  final searchFocus = FocusNode();
  final searchText = TextEditingController();
  late final ScrollController scroll;
  int get columns => launcher.columns;
  double get size => launcher.size;
  bool get labels => launcher.labels;
  List<String> get dock => launcher.dock;
  List<String> get hidden => launcher.hidden;
  Map<String, List<String>> get folders => launcher.folders;
  double get folderW => size * opts.d('fW', opts.d('fIcon', 1)).clamp(.6, 2.2);
  double get folderH => size * opts.d('fH', opts.d('fIcon', 1)).clamp(.6, 2.2);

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
    searchText.dispose();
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

  bool tempHidden(String id) {
    final map = opts.v['tempHide'] as Map?;
    final until = (map?[id] as num?)?.toInt() ?? 0;
    return until > DateTime.now().millisecondsSinceEpoch;
  }

  void hideFor(String id, Duration d) {
    final map = <String, dynamic>{
      ...?(opts.v['tempHide'] as Map?)?.cast<String, dynamic>(),
    };
    map[id] = DateTime.now().add(d).millisecondsSinceEpoch;
    opts.set('tempHide', map);
  }

  Widget icon(Map a, double s) {
    final base = opts.d('drawerGlow', 0).clamp(0.0, 22.0);
    if (base == 0) return iconView(a['icon'] as Uint8List, s);
    final mode = opts.n('drawerGlowMode', 0);
    final seed = (a['package'] as String).hashCode % 360;
    final picture = iconView(a['icon'] as Uint8List, s);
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
        child: picture,
      );
    });
  }

  TextStyle labelStyle([double extra = 0]) => TextStyle(
        fontSize: launcher.labelSize + extra,
        fontFamily: fontFamily(launcher.font),
        fontWeight:
            launcher.labelBold ? FontWeight.bold : FontWeight.normal,
        color: hueColor(opts.d('drawerLabelHue', 0),
            opts.d('drawerLabelSat', 0), opts.d('drawerLabelLight', 1)),
      );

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
                  style: labelStyle()),
            ),
        ]),
      );

  void saveHistory(String q) {
    if (!opts.b('sbHistory', true) || q.trim().isEmpty) return;
    final old = (opts.v['sbHistoryList'] as List?)?.cast<String>() ?? [];
    opts.set('sbHistoryList',
        [q.trim(), ...old.where((x) => x != q.trim())].take(8).toList());
  }

  void open(Map a) {
    saveHistory(query);
    launcher.record(a['package'] as String);
    channel.invokeMethod('launch', a['package']);
    if (opts.b('drawerAutoClose', true)) {
      if (!opts.b('drawerRemember') && scroll.hasClients) scroll.jumpTo(0);
      widget.onClose?.call();
    }
  }

  Widget appTile(Map a, {VoidCallback? before}) {
    final body = tile(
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
    if (!opts.b('fSwallow')) return body;
    return LongPressDraggable<Map>(
      data: a,
      feedback: Material(
        type: MaterialType.transparency,
        child: Transform.scale(scale: 1.15, child: icon(a, size)),
      ),
      childWhenDragging: Opacity(opacity: .35, child: body),
      child: body,
    );
  }

  Widget folderTile(String name, {double? width, double? height}) {
    final raw = opts.v['cover:$name'] as String?;
    final cover = (raw != null && raw.isNotEmpty) ? raw : null;
    final w = width ?? folderW;
    final h = height ?? folderH;
    final s = min(w, h);
    final look = opts.n('fLook', 0);
    final shape = opts.n('fShape', 0);
    final r = look == 6
        ? s * .16
        : switch (shape) {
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
    final bg = look == 6
        ? Colors.black.withAlpha(115)
        : (opts.b('fMatchWin')
                ? hueColor(opts.d('fWinHue', 260), opts.d('fWinSat', .3),
                    opts.d('fWinLight', .2))
                : hueColor(opts.d('fBgHue', 260), opts.d('fBgSat', .35),
                    opts.d('fBgLight', .3)))
            .withAlpha((255 * (1 - opts.d('fClear', .25))).round());
    final inside = byIds(folders[name]!);
    final locked = (opts.v['fPin:$name'] as String?)?.isNotEmpty ?? false;
    Widget body() {
      if (cover != null) {
        return Image.file(File(cover),
            fit: BoxFit.cover,
            cacheWidth: 512,
            errorBuilder: (_, __, ___) => const Icon(Icons.folder));
      }
      if (opts.b('fSmartFace') && inside.isNotEmpty) {
        final best = [...inside]
          ..sort((a, b) => useScore(b).compareTo(useScore(a)));
        return Center(child: icon(best.first, s * .72));
      }
      if (look == 6) {
        final big = (min(w, h) - 30) / 2;
        Widget tappable(Map a, double s2) => GestureDetector(
              onTap: () => open(a),
              child: icon(a, s2),
            );
        Widget slot(int i) => i < inside.length
            ? tappable(inside[i], big)
            : SizedBox(width: big, height: big);
        final mini = (big - 6) / 2;
        return Padding(
          padding: const EdgeInsets.all(10),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              slot(0),
              slot(1),
            ]),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              SizedBox(
                width: big,
                height: big,
                child: Wrap(spacing: 6, runSpacing: 6, children: [
                  for (var i = 3; i < 7; i++)
                    i < inside.length
                        ? tappable(inside[i], mini)
                        : Container(
                            width: mini,
                            height: mini,
                            decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(mini * .3)),
                          ),
                ]),
              ),
              slot(2),
            ]),
          ]),
        );
      }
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

    final notifCount = inside
        .where((a) =>
            (launcher.uses[a['package']] ?? const [0, 0, 0, 0])[
                DateTime.now().hour ~/ 6] >
            0)
        .length;
    Widget picture = Stack(clipBehavior: Clip.none, children: [
      Container(
        width: w,
        height: h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(r),
            topRight: Radius.circular(shape == 7 && look != 6 ? s * .08 : r),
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
        child: FolderCover(width: w, height: h, apps: body()),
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
      if (opts.b('fNotif') && notifCount > 0)
        Positioned(
          top: -6,
          left: -6,
          child: CircleAvatar(
            radius: 11,
            backgroundColor: Colors.red,
            child: Text('$notifCount',
                style: const TextStyle(fontSize: 11, color: Colors.white)),
          ),
        ),
      if (locked || opts.b('fLock'))
        const Positioned(
          bottom: -6,
          right: -6,
          child: CircleAvatar(
              radius: 11,
              backgroundColor: Colors.black87,
              child: Icon(Icons.lock, size: 12, color: Colors.white)),
        ),
    ]);
    if (opts.b('fTilt')) {
      picture = Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .0012)
          ..rotateX(.1)
          ..rotateY(-.08),
        child: picture,
      );
    }
    Widget whole = RepaintBoundary(
      child: tile(
        picture,
        name,
        onTap: () => openFolder(name),
        onLongPress: () =>
            opts.b('fPeek') ? peekFolder(name) : folderMenu(name),
      ),
    );
    if (opts.b('fWave')) {
      final power = opts.d('fWavePower', 6).clamp(0.0, 14.0);
      final mode = opts.n('fWaveMode', 0).clamp(0, 7);
      final cached = whole;
      whole = LiveFx(builder: (t) {
        final a = sin(t * pi * 2);
        final b = cos(t * pi * 2);
        return switch (mode) {
          1 => Transform.scale(scale: 1 + a * power / 220, child: cached),
          2 => Transform.rotate(angle: a * power / 160, child: cached),
          3 => Transform.translate(
              offset: Offset(0, -a.abs() * power), child: cached),
          4 => Transform.translate(
              offset: Offset(b * power / 2, a * power), child: cached),
          5 => Transform.translate(
              offset: Offset(sin(t * pi * 8) * power / 2, 0), child: cached),
          6 => Transform.rotate(angle: a * power / 90, child: cached),
          7 => Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(
                  1 + a * power / 160, 1 - a * power / 160, 1),
              child: cached),
          _ => Transform.translate(
              offset: Offset(0, a * power),
              child: Transform.rotate(angle: a * .02, child: cached)),
        };
      });
    }
    if (!opts.b('fSwallow')) return whole;
    final cached = whole;
    return DragTarget<Map>(
      onAcceptWithDetails: (d) {
        final id = d.data['package'] as String;
        change(() {
          for (final l in folders.values) {
            l.remove(id);
          }
          folders.removeWhere((k, l) => k != name && l.isEmpty);
          (folders[name] ??= []).add(id);
        });
      },
      builder: (_, candidate, __) => Transform.scale(
        scale: candidate.isEmpty ? 1 : 1.12,
        child: cached,
      ),
    );
  }

  void peekFolder(String name) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(name),
        content: SizedBox(
          width: 300,
          height: 300,
          child: GridView(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, mainAxisExtent: 96),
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
                folderMenu(name);
              },
              child: const Text('خيارات المجلد')),
          FilledButton(
              onPressed: () {
                Navigator.pop(c);
                openFolder(name);
              },
              child: const Text('فتح')),
        ],
      ),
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

  Widget waveWrap(Widget child, int i) {
    if (!opts.b('drawerWave') || i < 0) return child;
    final power = opts.d('drawerWavePower', 6).clamp(0.0, 14.0);
    final cached = RepaintBoundary(child: child);
    return LiveFx(builder: (t) {
      final phase = t + (i % columns) / columns + (i ~/ columns) / 6;
      return Transform.translate(
        offset: Offset(0, sin(phase * pi * 2) * power),
        child: cached,
      );
    });
  }

  Widget cellOf(Object it, [int i = -1]) {
    var cell = switch (it) {
      Map a => appTile(a),
      'settings' => settingsTile(
          () => openSettings(context, widget.store), size,
          label: labels),
      String name => folderTile(name),
      _ => const SizedBox(),
    };
    cell = waveWrap(cell, i);
    if (query.isEmpty || !opts.b('sbMagnet', true) || i < 0) return cell;
    if (i == 0) {
      return Transform.scale(
        scale: 1.18,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: hueColor(opts.d('sbAccentHue', 280), .9, .65),
                  blurRadius: 28,
                  spreadRadius: 2),
            ],
          ),
          child: cell,
        ),
      );
    }
    return Opacity(opacity: i > 3 ? .55 : .85, child: cell);
  }

  Widget listDrawer(List<Object> items, List<String> folderNames) {
    final all = <Object>[...folderNames, ...items];
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: all.length,
      itemBuilder: (_, i) {
        final it = all[i];
        if (it is Map) {
          return waveWrap(
            Padding(
              padding: EdgeInsets.symmetric(vertical: 6 + launcher.gapY / 2),
              child: Row(children: [
                GestureDetector(
                  onTap: () => open(it),
                  onLongPress: () => menu(it),
                  child: icon(it, size),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: InkWell(
                    onTap: () => open(it),
                    onLongPress: () => menu(it),
                    child: Text(it['name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle(3)),
                  ),
                ),
              ]),
            ),
            i,
          );
        }
        if (it == 'settings') {
          return ListTile(
            leading: settingsTile(
                () => openSettings(context, widget.store), size,
                label: false),
            title: const Text('الإعدادات'),
            onTap: () => openSettings(context, widget.store),
          );
        }
        return ListTile(
          leading: const Icon(Icons.folder, size: 40),
          title: Text(it as String),
          onTap: () => openFolder(it),
          onLongPress: () => folderMenu(it),
        );
      },
    );
  }

  Widget drawer(List<Object> items, List<String> folderNames) {
    if (launcher.view == 1) return listDrawer(items, folderNames);
    if (query.isNotEmpty && opts.b('sbOneRow')) {
      return ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (_, i) => SizedBox(
            width: size + 34, height: size + 40, child: cellOf(items[i], i)),
      );
    }
    if (launcher.horizontal && query.isEmpty) {
      final all = [...folderNames, ...items];
      final per = columns * launcher.rows;
      final pages = max(1, (all.length / per).ceil());
      final loop = opts.b('drawerLoop');
      return PageView.builder(
        controller: PageController(initialPage: loop ? pages * 500 : 0),
        itemCount: loop ? null : pages,
        itemBuilder: (_, raw) {
          final p = raw % pages;
          return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisExtent: size + 40 + launcher.gapY,
                  crossAxisSpacing: launcher.gapX),
              itemCount: (all.length - p * per).clamp(0, per),
              itemBuilder: (_, i) => cellOf(all[p * per + i], i));
        },
      );
    }

    final lettersOn = opts.b('drawerFastScroll', true) && query.isEmpty;
    final screenW = MediaQuery.sizeOf(context).width - (lettersOn ? 26 : 0);
    final cellW = screenW / columns;
    final rowH = size + 40 + launcher.gapY;
    final hasFolder = folderNames.isNotEmpty;
    final spanC = opts.n('fSpanC', 0) > 0
        ? opts.n('fSpanC', 1).clamp(1, columns)
        : (folderW / cellW).ceil().clamp(1, columns);
    final spanR = opts.n('fSpanR', 0) > 0
        ? opts.n('fSpanR', 1).clamp(1, 4)
        : (folderH / rowH).ceil().clamp(1, 3);
    final folderRow = opts.n('fRow', -1) >= 0
        ? opts.n('fRow', 0).clamp(0, 30)
        : max(0,
            ((opts.d('fY', -1).clamp(-1.0, 1.0) + 1) / 2 * 6).round() +
                opts.n('fRows', 0));
    final folderCol = opts.n('fCol', -1) >= 0
        ? opts.n('fCol', 0).clamp(0, columns - spanC)
        : ((opts.d('fX', 0).clamp(-1.0, 1.0) + 1) /
                2 *
                (columns - spanC))
            .round();
    // The folder fills its cells exactly: same width and height as the
    // app arrangement area it sits on, no gap around it.
    final fillW = spanC * cellW;
    final fillH = spanR * rowH - (labels ? launcher.labelSize + 12 : 0);

    bool inFolder(int r, int c) =>
        hasFolder &&
        r >= folderRow &&
        r < folderRow + spanR &&
        c >= folderCol &&
        c < folderCol + spanC;

    final placed = <Widget>[];
    var r = 0, c = 0;
    for (final (i, it) in items.indexed) {
      while (inFolder(r, c)) {
        c++;
        if (c >= columns) {
          c = 0;
          r++;
        }
      }
      placed.add(Positioned(
        left: c * cellW + launcher.gapX / 2,
        top: r * rowH,
        width: cellW - launcher.gapX,
        height: rowH,
        child: cellOf(it, i),
      ));
      c++;
      if (c >= columns) {
        c = 0;
        r++;
      }
    }
    final totalRows = max(r + 1, hasFolder ? folderRow + spanR : 0);
    final double mmLeft = (folderCol * cellW + opts.d('fMmX', 0) * 6.3)
        .clamp(0.0, max(0.0, screenW - spanC * cellW))
        .toDouble();
    final double mmTop = (folderRow * rowH + opts.d('fMmY', 0) * 6.3)
        .clamp(0.0, max(0.0, (totalRows - spanR) * rowH))
        .toDouble();

    final board = SizedBox(
      height: totalRows * rowH,
      child: Stack(clipBehavior: Clip.none, children: [
        ...placed,
        if (hasFolder)
          Positioned(
            left: mmLeft,
            top: mmTop,
            width: spanC * cellW,
            height: spanR * rowH,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final n in folderNames)
                  Opacity(
                    opacity: openName == n ? 0 : 1,
                    child: folderTile(n, width: fillW, height: fillH),
                  ),
              ],
            ),
          ),
      ]),
    );

    final list = NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n is OverscrollNotification &&
            n.overscroll < -8 &&
            opts.b('drawerSwipeSearch', true)) {
          searchFocus.requestFocus();
        }
        if (opts.b('drawerFollow') && n is ScrollUpdateNotification) {
          setState(() => offset = n.metrics.pixels);
        }
        return false;
      },
      child: ListView(
        controller: scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (opts.b('drawerFollow'))
            Transform.translate(
                offset: Offset(sin(offset / 220) * 10, 0), child: board)
          else
            board,
        ],
      ),
    );
    if (!lettersOn) return list;
    final letterSet = <String>{};
    for (final it in items) {
      if (it is Map) {
        final n = (it['name'] as String).trim();
        if (n.isNotEmpty) letterSet.add(n[0].toUpperCase());
      }
    }
    final letters = letterSet.toList()..sort();
    return Stack(children: [
      list,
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
                    scroll.animateTo((i ~/ columns) * rowH,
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

  Future<Set<String>?> pickApps(String title, Set<String> start) async {
    final chosen = {...start};
    var q = '';
    return showDialog<Set<String>>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          final shown = apps.where((a) =>
              !hidden.contains(a['package']) &&
              (a['name'] as String).toLowerCase().contains(q.toLowerCase()));
          return AlertDialog(
            title: Text('$title (${chosen.length})'),
            content: SizedBox(
              width: 340,
              height: 460,
              child: Column(children: [
                TextField(
                  onChanged: (v) => set(() => q = v),
                  decoration: const InputDecoration(
                      hintText: 'ابحث عن تطبيق',
                      prefixIcon: Icon(Icons.search)),
                ),
                Expanded(
                  child: ListView(children: [
                    for (final a in shown)
                      CheckboxListTile(
                        value: chosen.contains(a['package']),
                        onChanged: (v) => set(() => v == true
                            ? chosen.add(a['package'] as String)
                            : chosen.remove(a['package'])),
                        secondary: icon(a, 40),
                        title: Text(a['name'] as String,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                  ]),
                ),
              ]),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('إلغاء')),
              FilledButton(
                  onPressed: () => Navigator.pop(c, chosen),
                  child: const Text('تأكيد')),
            ],
          );
        },
      ),
    );
  }

  Future<void> newFolder(String? firstId) async {
    final n = await askName(context, '', 'اسم المجلد');
    if (n == null || n.trim().isEmpty || !mounted) return;
    final chosen = await pickApps(
        'اختر تطبيقات «$n»', firstId == null ? {} : {firstId});
    if (chosen == null || chosen.isEmpty) return;
    change(() {
      for (final l in folders.values) {
        l.removeWhere(chosen.contains);
      }
      folders.removeWhere((_, l) => l.isEmpty);
      folders[n.trim()] = chosen.toList();
    });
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
            item(Icons.timer_off, 'إخفاء مؤقت: ساعة',
                () => hideFor(id, const Duration(hours: 1))),
            item(Icons.timer_off_outlined, 'إخفاء مؤقت: يوم',
                () => hideFor(id, const Duration(days: 1))),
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
              item(Icons.create_new_folder, 'مجلد جديد واختيار تطبيقاته',
                  () => newFolder(id)),
            ],
          ]),
        );
      },
    );
  }

  void folderMenu(String name) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          ListTile(leading: const Icon(Icons.folder), title: Text(name)),
          ListTile(
            leading: const Icon(Icons.folder_open),
            title: const Text('فتح المجلد'),
            onTap: () {
              Navigator.pop(c);
              openFolder(name);
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('إعدادات المجلدات'),
            onTap: () {
              Navigator.pop(c);
              openSettings(context, widget.store);
            },
          ),
        ]),
      ),
    );
  }

  Future<void> openFolder(String name) async {
    final pin = opts.v['fPin:$name'] as String? ?? '';
    final needPin =
        pin.isNotEmpty && (opts.b('fSmartLock') || !unlocked.contains(name));
    if (needPin) {
      final entered = await askName(context, '', 'الرقم السري للمجلد');
      if (!mounted) return;
      if (entered != pin) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('الرقم السري غلط')));
        return;
      }
      unlocked.add(name);
    }
    final anim = opts.n('fAnim', 1);
    setState(() => openName = name);
    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: name,
      transitionDuration: const Duration(milliseconds: 320),
      transitionBuilder: (_, a, __, child) {
        final t = Curves.easeOutBack.transform(a.value.clamp(0.0, 1.0));
        return switch (anim) {
          0 => child,
          2 => Opacity(opacity: a.value, child: child),
          3 => Transform.translate(
              offset: Offset(0, (1 - a.value) * 120), child: child),
          4 => Transform.rotate(
              angle: (1 - a.value) * .5,
              child: Transform.scale(scale: .6 + .4 * t, child: child)),
          _ => Transform.scale(scale: .6 + .4 * t, child: child),
        };
      },
      pageBuilder: (c, _, __) => AlertDialog(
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
    if (mounted) setState(() => openName = null);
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

  bool matches(String name, String q) {
    final n = name.toLowerCase(), s = q.toLowerCase().trim();
    if (n.contains(s)) return true;
    if (!opts.b('sbFuzzy', true)) return false;
    var i = 0;
    for (final ch in n.split('')) {
      if (i < s.length && ch == s[i]) i++;
    }
    return i == s.length;
  }

  String? calcResult() {
    if (!opts.b('sbCalc', true)) return null;
    final m = RegExp(r'^\s*(-?\d+(?:\.\d+)?)\s*([+\-*/x×])\s*(-?\d+(?:\.\d+)?)\s*$')
        .firstMatch(query);
    if (m == null) return null;
    final a = double.parse(m[1]!), b = double.parse(m[3]!);
    final r = switch (m[2]) {
      '+' => a + b,
      '-' => a - b,
      '/' => b == 0 ? double.nan : a / b,
      _ => a * b,
    };
    if (r.isNaN) return 'ما بتتقسم على صفر';
    return '= ${r == r.roundToDouble() ? r.round() : r.toStringAsFixed(2)}';
  }

  String? unitResult() {
    if (!opts.b('sbUnits', true)) return null;
    final m = RegExp(r'^\s*(-?\d+(?:\.\d+)?)\s*(km|كيلو|kg|متر|m|cm|سم|دولار|\$|c|فهرنهايت|f)\s*$',
            caseSensitive: false)
        .firstMatch(query);
    if (m == null) return null;
    final v = double.parse(m[1]!);
    final u = m[2]!.toLowerCase();
    String f(double x) => x == x.roundToDouble() ? '${x.round()}' : x.toStringAsFixed(2);
    return switch (u) {
      'km' || 'كيلو' => '= ${f(v * 1000)} متر',
      'kg' => '= ${f(v * 1000)} غرام',
      'متر' || 'm' => '= ${f(v * 100)} سم',
      'cm' || 'سم' => '= ${f(v / 100)} متر',
      'دولار' || r'$' => 'حوّلها بسعر اليوم من قوقل تحت',
      'c' => '= ${f(v * 9 / 5 + 32)} فهرنهايت',
      _ => '= ${f((v - 32) * 5 / 9)} مئوية',
    };
  }

  Widget answerCard(String text, IconData icon) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(children: [
          Icon(icon, color: hueColor(opts.d('sbAccentHue', 280), .9, .65)),
          const SizedBox(width: 10),
          Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        ]),
      );

  Widget providers() {
    final q = Uri.encodeQueryComponent(query);
    final list = <(String, String, IconData, String)>[
      ('sbGoogle', 'قوقل', Icons.search, 'https://www.google.com/search?q=$q'),
      ('sbYoutube', 'يوتيوب', Icons.play_circle, 'https://www.youtube.com/results?search_query=$q'),
      ('sbPlay', 'متجر بلاي', Icons.shop, 'https://play.google.com/store/search?q=$q'),
      ('sbWiki', 'ويكيبيديا', Icons.menu_book, 'https://ar.wikipedia.org/w/index.php?search=$q'),
      ('sbMaps', 'الخرائط', Icons.map, 'https://www.google.com/maps/search/$q'),
      ('sbSpotify', 'سبوتيفاي', Icons.music_note, 'https://open.spotify.com/search/$q'),
    ].where((p) => opts.b(p.$1, p.$1 == 'sbGoogle' || p.$1 == 'sbYoutube' || p.$1 == 'sbPlay')).toList();
    if (list.isEmpty) return const SizedBox();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(children: [
        const Text('ابحث باستخدام: '),
        for (final p in list)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ActionChip(
              avatar: Icon(p.$3, size: 18),
              label: Text(p.$2),
              onPressed: () {
                saveHistory(query);
                designChannel.invokeMethod('openUrl', p.$4);
              },
            ),
          ),
      ]),
    );
  }

  Widget historyChips() {
    if (!opts.b('sbHistory', true) || query.isNotEmpty) return const SizedBox();
    final old = (opts.v['sbHistoryList'] as List?)?.cast<String>() ?? [];
    if (old.isEmpty) return const SizedBox();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(children: [
        const Icon(Icons.history, size: 18),
        const SizedBox(width: 6),
        for (final h in old)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ActionChip(
              label: Text(h),
              onPressed: () {
                searchText.text = h;
                setState(() => query = h);
              },
            ),
          ),
      ]),
    );
  }

  Widget searchBar() {
    final surface = hueColor(opts.d('sbHue', 260), opts.d('sbSat', .25),
            opts.d('sbLight', .18))
        .withAlpha((255 * (1 - opts.d('sbClear', 0))).round());
    final text = hueColor(opts.d('sbTextHue', 0), opts.d('sbTextSat', 0),
        opts.d('sbTextLight', 1));
    final accent = hueColor(opts.d('sbAccentHue', 280),
        opts.d('sbAccentSat', .9), opts.d('sbAccentLight', .65));
    final radius = opts.d('sbRadius', 30).clamp(0.0, 40.0);
    final logo = opts.n('sbLogo', 0).clamp(0, 5);
    const logoIcons = [
      Icons.search, Icons.g_mobiledata, Icons.star,
      Icons.bolt, Icons.favorite, Icons.circle_outlined,
    ];
    final hint = (opts.v['sbHint'] as String?)?.isNotEmpty == true
        ? opts.v['sbHint'] as String
        : 'ابحث عن تطبيق';
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FractionallySizedBox(
        widthFactor: opts.d('sbWidth', 1).clamp(.6, 1.0),
        child: LiveFx(builder: (t) {
          final radar = opts.b('sbRadar', true) && query.isNotEmpty;
          return Stack(clipBehavior: Clip.none, children: [
            if (radar)
              for (var i = 0; i < 3; i++)
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1 + ((t + i / 3) % 1) * .12,
                    child: Opacity(
                      opacity: (1 - ((t + i / 3) % 1)) * .5,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(radius + 12),
                          border: Border.all(color: accent, width: 2),
                        ),
                      ),
                    ),
                  ),
                ),
            Container(
              height: opts.d('sbHeight', 56).clamp(42.0, 76.0),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(radius),
                border: opts.b('sbOutline')
                    ? Border.all(color: accent, width: 2)
                    : null,
                boxShadow: [
                  if (opts.b('sbShadow', true))
                    const BoxShadow(
                        color: Colors.black54,
                        blurRadius: 12,
                        offset: Offset(0, 5)),
                  if (opts.b('sbGlow'))
                    BoxShadow(color: accent, blurRadius: 22, spreadRadius: 2),
                ],
              ),
              child: TextField(
                controller: searchText,
                focusNode: searchFocus,
                autofocus: launcher.keyboard,
                onChanged: (v) => setState(() => query = v),
                onSubmitted: saveHistory,
                style: TextStyle(color: text, fontSize: 16),
                cursorColor: accent,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(color: text.withAlpha(170)),
                  prefixIcon: logo < 5 ? Icon(logoIcons[logo], color: accent) : null,
                  suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (opts.b('sbWeather'))
                      Icon(Icons.wb_sunny, color: accent, size: 20),
                    if (query.isNotEmpty && opts.b('sbClearBtn', true))
                      IconButton(
                        icon: Icon(Icons.clear, color: accent),
                        onPressed: () {
                          searchText.clear();
                          setState(() => query = '');
                        },
                      ),
                    if (opts.b('sbVoice', true))
                      IconButton(
                        icon: Icon(Icons.mic, color: accent),
                        onPressed: () => designChannel.invokeMethod('voice'),
                      ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const SearchSettingsPage())),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(Icons.tune, color: accent),
                      ),
                    ),
                  ]),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ]);
        }),
      ),
    );
  }

  Widget livingBackground(Widget child) {
    if (!opts.b('drawerWall') && !opts.b('drawerFollow')) {
      final tint = hueColor(opts.d('drawerHue', 260), opts.d('drawerSat', .5),
          opts.d('drawerLight', .12));
      return ColoredBox(
        color: tint.withAlpha((255 * opts.d('drawerTint', .35)).round()),
        child: child,
      );
    }
    final cached = child;
    return LiveFx(builder: (t) {
      final move = opts.b('drawerWall')
          ? t * opts.d('drawerWallPower', 1).clamp(0.0, 1.0)
          : 0.0;
      final mode = opts.n('drawerWallMove', 0);
      final followShift = opts.b('drawerFollow') ? offset / 8 : 0.0;
      final hueShift = switch (mode) {
        1 => 70 * move,
        2 => 150 * move,
        _ => 0.0,
      };
      final top = hueColor(
          opts.d('drawerHue', 260) + hueShift + followShift,
          opts.d('drawerSat', .5),
          opts.d('drawerLight', .12) + (mode == 1 ? .08 * move : 0));
      final bottom = hueColor(
          opts.d('drawerHue', 260) - hueShift + followShift,
          opts.d('drawerSat', .5),
          (opts.d('drawerLight', .12) * .5).clamp(0.0, 1.0));
      final alpha = (255 * opts.d('drawerTint', .35)).round();
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-1 + 2 * move, -1),
            end: Alignment(1 - 2 * move, 1),
            colors: [top.withAlpha(alpha), bottom.withAlpha(alpha)],
          ),
        ),
        child: Stack(children: [
          if (mode == 3 && opts.b('drawerWall'))
            Positioned.fill(
              child: LayoutBuilder(builder: (_, box) {
                return Stack(children: [
                  for (var i = 0; i < 60; i++)
                    Positioned(
                      left: (i * 73 % 100) / 100 * box.maxWidth,
                      top: (((i * 37 % 100) / 100) +
                              move * .08 * (i % 3 + 1)) %
                          1 *
                          box.maxHeight,
                      child: CircleAvatar(
                        radius: i % 5 == 0 ? 2.2 : 1.2,
                        backgroundColor: Colors.white.withAlpha(
                            (90 + 140 * ((i + move * 10) % 1)).round()),
                      ),
                    ),
                ]);
              }),
            ),
          cached,
        ]),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final searching = query.isNotEmpty;
    final tabsOn = opts.b('drawerTabs', true) && !searching;
    final activeTab = tabsOn ? tab.clamp(0, 1) : 0;
    final inFolders = folders.values.expand((l) => l).toSet();
    final shown = apps.where((a) {
      final id = a['package'] as String;
      if (tempHidden(id)) return false;
      if (hidden.contains(id) &&
          !(searching && !opts.b('appsHideFromSearch', true))) {
        return false;
      }
      if (searching) return matches(a['name'] as String, query);
      if (opts.b('appsFocus') &&
          (a['category'] == 0 || a['category'] == 4)) {
        return false;
      }
      return !inFolders.contains(id);
    }).toList();
    if (searching) {
      shown.sort((a, b) {
        int rank(Map x) =>
            (x['name'] as String).toLowerCase().startsWith(query.toLowerCase())
                ? 0
                : 1;
        return rank(a).compareTo(rank(b));
      });
      if (opts.b('sbAutoOpen') && shown.length == 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && query.isNotEmpty) open(shown.first);
        });
      }
    } else if (activeTab == 1) {
      shown.sort((a, b) => useScore(b).compareTo(useScore(a)));
    } else if (launcher.sortMode == 0) {
      shown.sort((a, b) => (a['name'] as String)
          .toLowerCase()
          .compareTo((b['name'] as String).toLowerCase()));
    } else if (launcher.sortMode == 1) {
      shown.sort((a, b) => useScore(b).compareTo(useScore(a)));
    } else if (launcher.sortMode == 2) {
      int nowScore(Map a) =>
          (launcher.uses[a['package']] ?? const [0, 0, 0, 0])[
              DateTime.now().hour ~/ 6];
      shown.sort((a, b) {
        final byNow = nowScore(b).compareTo(nowScore(a));
        return byNow != 0 ? byNow : useScore(b).compareTo(useScore(a));
      });
    }
    final folderMatches = searching && opts.b('sbFolders', true)
        ? folders.keys.where((n) => matches(n, query)).toList()
        : <String>[];
    final names = searching ? <String>[] : folders.keys.toList();
    final List<Object> items = activeTab == 1
        ? [...shown.where((a) => useScore(a) > 0)]
        : [
            if (!searching) 'settings',
            ...folderMatches,
            ...shown,
          ];
    final docked = launcher.dockOn
        ? byIds(launcher.shownDock).take(launcher.dockMax).toList()
        : <Map>[];
    final place = opts.n('drawerSearch', 0);
    final top = topApps;
    final calc = searching ? calcResult() : null;
    final unit = searching ? unitResult() : null;

    return livingBackground(
      Column(children: [
        if (place == 0) searchBar(),
        if (place == 0) historyChips(),
        if (searching && calc != null) answerCard(calc, Icons.calculate),
        if (searching && unit != null) answerCard(unit, Icons.swap_horiz),
        if (tabsOn)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              for (final (i, l) in ['الكل', 'الأكثر استخداماً'].indexed)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                      label: Text(l),
                      selected: activeTab == i,
                      onSelected: (_) => setState(() => tab = i)),
                ),
            ]),
          ),
        if (message != null)
          Padding(padding: const EdgeInsets.all(24), child: Text(message!)),
        if (launcher.topUsed && !searching && activeTab == 0 && top.isNotEmpty)
          SizedBox(
            height: size + 40 + launcher.gapY,
            child: Row(children: [
              for (final (i, a) in top.indexed)
                Expanded(child: waveWrap(appTile(a), i)),
            ]),
          ),
        Expanded(
          child: entrance(drawer(
              items, activeTab == 0 && !searching ? names : const [])),
        ),
        if (searching) providers(),
        if (place == 1) historyChips(),
        if (place == 1) searchBar(),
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
