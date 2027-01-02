import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

final launcher = LauncherConfig();

class LauncherConfig extends ChangeNotifier {
  int columns = 4, rows = 5, view = 0, dockMax = 5, folderColumns = 3, shape = 0;
  double size = 52, labelSize = 12, gapX = 0, gapY = 0;
  bool labelBold = false;
  double radius = 0.2, border = 0, glow = 0, inset = 0;
  int backdrop = 0, borderColor = 3;
  bool labels = true, dockOn = true;
  List<String> dock = [], hidden = [];
  Map<String, List<String>> folders = {};
  List<Map> apps = [];
  bool keyboard = false, topUsed = false, horizontal = false;
  int font = 0;
  int wallpaper = 0;
  int iconStyle = 0;
  String iconPack = '';
  String wallPath = '';
  double dim = 0.2, blur = 0;
  bool smartDock = false;
  int sortMode = 0, effect = 0;
  int wallAnim = 1;
  double wallSpeed = 1;
  int dockBg = 1, dockColor = 0, dockColor2 = 3;
  double dockOpacity = 0.35, dockRadius = 24;
  String dockPath = '';
  int folderAnim = 0;
  int blend1 = 0, blend2 = 3;
  double blendMix = 0.5;
  String? previous;
  Map<String, List<int>> uses = {};

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    previous = p.getString('launcher_undo');
    try {
      uses = {
        for (final e in (jsonDecode(p.getString('uses') ?? '{}') as Map).entries)
          e.key as String: List<int>.from(e.value)
      };
    } catch (_) {}
    final raw = p.getString('launcher');
    if (raw == null) return;
    try {
      _apply(raw);
    } catch (_) {
      await p.setString('launcher_backup', raw);
    }
  }

  String export() => jsonEncode({
        'columns': columns, 'rows': rows, 'view': view, 'size': size,
        'labels': labels, 'labelSize': labelSize, 'labelBold': labelBold,
        'gapX': gapX, 'gapY': gapY,
        'dockMax': dockMax, 'dockOn': dockOn,
        'folderColumns': folderColumns, 'shape': shape,
        'radius': radius, 'border': border, 'glow': glow, 'inset': inset,
        'backdrop': backdrop, 'borderColor': borderColor,
        'smartDock': smartDock, 'sortMode': sortMode, 'effect': effect,
        'wallAnim': wallAnim, 'wallSpeed': wallSpeed,
        'dockBg': dockBg, 'dockColor': dockColor, 'dockColor2': dockColor2,
        'dockOpacity': dockOpacity, 'dockRadius': dockRadius,
        'dockPath': dockPath, 'folderAnim': folderAnim,
        'blend1': blend1, 'blend2': blend2, 'blendMix': blendMix,
        'keyboard': keyboard, 'topUsed': topUsed,
        'horizontal': horizontal, 'font': font, 'wallpaper': wallpaper,
        'iconStyle': iconStyle, 'iconPack': iconPack, 'wallPath': wallPath,
        'dim': dim, 'blur': blur, 'dock': dock, 'hidden': hidden, 'folders': folders,
      });

  void _apply(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final d = List<String>.from(j['dock'] ?? []);
    final h = List<String>.from(j['hidden'] ?? []);
    final f = <String, List<String>>{
      for (final e in ((j['folders'] ?? {}) as Map).entries)
        e.key as String: List<String>.from(e.value)
    };
    columns = ((j['columns'] ?? 4) as int).clamp(1, 10);
    rows = ((j['rows'] ?? 5) as int).clamp(1, 12);
    view = ((j['view'] ?? 0) as int).clamp(0, 1);
    size = ((j['size'] ?? 52) as num).toDouble().clamp(36, 64);
    labelSize = ((j['labelSize'] ?? 12) as num).toDouble().clamp(9, 18);
    labelBold = j['labelBold'] ?? false;
    gapX = ((j['gapX'] ?? 0) as num).toDouble().clamp(0, 24);
    gapY = ((j['gapY'] ?? 0) as num).toDouble().clamp(0, 32);
    labels = j['labels'] ?? true;
    dockOn = j['dockOn'] ?? true;
    smartDock = j['smartDock'] ?? false;
    sortMode = ((j['sortMode'] ?? 0) as int).clamp(0, 2);
    effect = ((j['effect'] ?? 0) as int).clamp(0, 3);
    wallAnim = ((j['wallAnim'] ?? 1) as int).clamp(0, 6);
    wallSpeed = ((j['wallSpeed'] ?? 1) as num).toDouble().clamp(0.2, 2);
    dockBg = ((j['dockBg'] ?? 1) as int).clamp(0, 3);
    dockColor = ((j['dockColor'] ?? 0) as int).clamp(0, 10);
    dockColor2 = ((j['dockColor2'] ?? 3) as int).clamp(0, 10);
    dockOpacity = ((j['dockOpacity'] ?? 0.35) as num).toDouble().clamp(0, 1);
    dockRadius = ((j['dockRadius'] ?? 24) as num).toDouble().clamp(0, 40);
    dockPath = j['dockPath'] ?? '';
    folderAnim = ((j['folderAnim'] ?? 0) as int).clamp(0, 4);
    blend1 = ((j['blend1'] ?? 0) as int).clamp(0, 10);
    blend2 = ((j['blend2'] ?? 3) as int).clamp(0, 10);
    blendMix = ((j['blendMix'] ?? 0.5) as num).toDouble().clamp(0, 1);
    keyboard = j['keyboard'] ?? false;
    topUsed = j['topUsed'] ?? false;
    horizontal = j['horizontal'] ?? false;
    font = ((j['font'] ?? 0) as int).clamp(0, 2);
    wallpaper = ((j['wallpaper'] ?? 0) as int).clamp(-1, 111);
    iconStyle = ((j['iconStyle'] ?? 0) as int).clamp(0, 6);
    iconPack = j['iconPack'] ?? '';
    wallPath = j['wallPath'] ?? '';
    dim = ((j['dim'] ?? 0.2) as num).toDouble().clamp(0, 0.8);
    blur = ((j['blur'] ?? 0) as num).toDouble().clamp(0, 15);
    dockMax = ((j['dockMax'] ?? 5) as int).clamp(3, 6);
    folderColumns = ((j['folderColumns'] ?? 3) as int).clamp(2, 4);
    shape = ((j['shape'] ?? 0) as int).clamp(0, 12);
    double n(String k, double d, double max) =>
        ((j[k] ?? d) as num).toDouble().clamp(0, max);
    radius = n('radius', 0.2, 0.5);
    border = n('border', 0, 4);
    glow = n('glow', 0, 14);
    inset = n('inset', 0, 0.2);
    backdrop = ((j['backdrop'] ?? 0) as int).clamp(0, 6);
    borderColor = ((j['borderColor'] ?? 3) as int).clamp(1, 6);
    dock = d;
    hidden = h;
    folders = f;
    notifyListeners();
  }

  Future<void> change(VoidCallback f) async {
    f();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('launcher', export());
  }

  int get _part => DateTime.now().hour ~/ 6;

  List<String> get shownDock {
    if (!smartDock) return dock;
    final ranked = uses.keys
        .where((id) => uses[id]![_part] > 0 && !hidden.contains(id))
        .toList()
      ..sort((a, b) => uses[b]![_part].compareTo(uses[a]![_part]));
    return {...ranked, ...dock}.take(dockMax).toList();
  }

  Future<void> record(String id) async {
    (uses[id] ??= [0, 0, 0, 0])[_part]++;
    final p = await SharedPreferences.getInstance();
    await p.setString('uses', jsonEncode(uses));
  }

  Future<void> clearUses() async {
    uses = {};
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove('uses');
  }

  Future<int> organize() async {
    const names = {
      0: 'ألعاب', 1: 'صوتيات', 2: 'فيديو', 3: 'صور',
      4: 'تواصل', 5: 'أخبار', 6: 'خرائط', 7: 'إنتاجية',
    };
    final taken = {...hidden, for (final l in folders.values) ...l};
    final groups = <String, List<String>>{};
    for (final a in apps) {
      final name = names[a['category']];
      final id = a['package'] as String;
      if (name != null && !taken.contains(id)) {
        (groups[name] ??= []).add(id);
      }
    }
    groups.removeWhere((n, l) => l.length < 2 && !folders.containsKey(n));
    if (groups.isEmpty) return 0;
    previous = export();
    final p = await SharedPreferences.getInstance();
    await p.setString('launcher_undo', previous!);
    await change(() {
      for (final e in groups.entries) {
        (folders[e.key] ??= []).addAll(e.value);
      }
    });
    return groups.values.fold<int>(0, (n, l) => n + l.length);
  }

  Future<void> undo() async {
    final raw = previous;
    if (raw == null) return;
    previous = null;
    await restore(raw);
    final p = await SharedPreferences.getInstance();
    await p.remove('launcher_undo');
  }

  Future<bool> restore(String raw) async {
    try {
      _apply(raw);
    } catch (_) {
      return false;
    }
    await change(() {});
    return true;
  }
}
