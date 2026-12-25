import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

final launcher = LauncherConfig();

class LauncherConfig extends ChangeNotifier {
  int columns = 4, dockMax = 5, folderColumns = 3, shape = 0;
  double size = 52, labelSize = 12;
  double radius = 0.2, border = 0, glow = 0, inset = 0;
  int backdrop = 0, borderColor = 3;
  bool labels = true, dockOn = true;
  List<String> dock = [], hidden = [];
  Map<String, List<String>> folders = {};
  List<Map> apps = [];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('launcher');
    if (raw == null) return;
    try {
      _apply(raw);
    } catch (_) {
      await p.setString('launcher_backup', raw);
    }
  }

  String export() => jsonEncode({
        'columns': columns, 'size': size, 'labels': labels,
        'labelSize': labelSize, 'dockMax': dockMax, 'dockOn': dockOn,
        'folderColumns': folderColumns, 'shape': shape,
        'radius': radius, 'border': border, 'glow': glow, 'inset': inset,
        'backdrop': backdrop, 'borderColor': borderColor,
        'dock': dock, 'hidden': hidden, 'folders': folders,
      });

  void _apply(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    // Parse everything first so a bad backup changes nothing.
    final d = List<String>.from(j['dock']);
    final h = List<String>.from(j['hidden']);
    final f = <String, List<String>>{
      for (final e in (j['folders'] as Map).entries)
        e.key as String: List<String>.from(e.value)
    };
    columns = ((j['columns'] ?? 4) as int).clamp(3, 6);
    size = ((j['size'] ?? 52) as num).toDouble().clamp(36, 56);
    labelSize = ((j['labelSize'] ?? 12) as num).toDouble().clamp(9, 15);
    labels = j['labels'] ?? true;
    dockOn = j['dockOn'] ?? true;
    dockMax = ((j['dockMax'] ?? 5) as int).clamp(3, 6);
    folderColumns = ((j['folderColumns'] ?? 3) as int).clamp(2, 4);
    shape = ((j['shape'] ?? 0) as int).clamp(0, 6);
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
