import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DesignElement {
  DesignElement(this.type,
      {this.x = 0.3, this.y = 0.4, this.size = 0.4, this.color = 0, this.text = ''});
  final String type; // text, box, circle
  double x, y, size; // fractions of the canvas
  int color;
  String text;

  Map<String, dynamic> toJson() => {
        'type': type, 'x': x, 'y': y, 'size': size, 'color': color, 'text': text,
      };

  static DesignElement fromJson(Map<String, dynamic> j) => DesignElement(j['type'],
      x: (j['x'] as num).toDouble(),
      y: (j['y'] as num).toDouble(),
      size: (j['size'] as num).toDouble(),
      color: j['color'],
      text: j['text']);
}

class Project {
  Project(this.id, this.name, this.updatedAt, [List<DesignElement>? elements])
      : elements = elements ?? [];
  final String id;
  String name;
  DateTime updatedAt;
  final List<DesignElement> elements;

  Map<String, dynamic> toJson() => {
        'v': 2,
        'id': id,
        'name': name,
        'updatedAt': updatedAt.toIso8601String(),
        'elements': [for (final e in elements) e.toJson()],
      };

  static Project fromJson(Map<String, dynamic> j) => Project(
      j['id'],
      j['name'],
      DateTime.parse(j['updatedAt']),
      [for (final e in j['elements'] ?? []) DesignElement.fromJson(e)]);
}

class Store extends ChangeNotifier {
  List<Project> projects = [];
  int accent = 0;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    accent = (p.getInt('accent') ?? 0).clamp(0, 2);
    final raw = p.getString('projects');
    if (raw == null) return;
    try {
      projects = [for (final j in jsonDecode(raw)) Project.fromJson(j)];
    } catch (_) {
      // Keep a copy of unreadable data instead of overwriting it.
      await p.setString('projects_backup', raw);
    }
  }

  Future<void> _save() async {
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'projects', jsonEncode([for (final x in projects) x.toJson()]));
    await p.setInt('accent', accent);
  }

  Future<void> create(String name) {
    final now = DateTime.now();
    projects.add(Project('${now.microsecondsSinceEpoch}', name, now));
    return _save();
  }

  Future<void> touch(Project x) {
    x.updatedAt = DateTime.now();
    return _save();
  }

  Future<void> rename(Project x, String name) {
    x.name = name;
    return touch(x);
  }

  Future<void> remove(Project x) {
    projects.remove(x);
    return _save();
  }

  Future<void> setAccent(int i) {
    accent = i;
    return _save();
  }
}
