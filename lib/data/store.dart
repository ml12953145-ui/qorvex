import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DesignElement {
  DesignElement(this.type,
      {this.x = 0.25, this.y = 0.35, this.size = 0.5, double? h, this.color = 0,
      this.text = '', this.turn = 0, this.opacity = 1, this.hidden = false,
      this.locked = false, this.shadow = false, this.page = 0})
      : h = h ?? (const ['text', 'clock', 'date', 'battery', 'weather'].contains(type)
            ? 0.14
            : type == 'bar' ? 0.04 : size);
  final String type; // text, box, circle, image, clock
  double x, y, size, h, turn, opacity;
  int color;
  String text;
  int page;
  bool hidden, locked, shadow;

  Map<String, dynamic> toJson() => {
        'type': type, 'x': x, 'y': y, 'size': size, 'h': h, 'color': color,
        'text': text, 'turn': turn, 'opacity': opacity, 'hidden': hidden,
        'locked': locked, 'shadow': shadow, 'page': page,
      };

  static DesignElement fromJson(Map<String, dynamic> j) {
    double? n(String k) => (j[k] as num?)?.toDouble();
    return DesignElement(j['type'],
        x: n('x')!, y: n('y')!, size: n('size')!, h: n('h'), color: j['color'],
        text: j['text'], turn: n('turn') ?? 0, opacity: n('opacity') ?? 1,
        hidden: j['hidden'] ?? false, locked: j['locked'] ?? false, shadow: j['shadow'] ?? false, page: j['page'] ?? 0);
  }
}

class Project {
  Project(this.id, this.name, this.updatedAt, [List<DesignElement>? elements])
      : elements = elements ?? [];
  final String id;
  String name;
  DateTime updatedAt;
  final List<DesignElement> elements;
  int pages = 1;

  Map<String, dynamic> toJson() => {
        'v': 3,
        'id': id,
        'name': name,
        'pages': pages,
        'updatedAt': updatedAt.toIso8601String(),
        'elements': [for (final e in elements) e.toJson()],
      };

  static Project fromJson(Map<String, dynamic> j) => Project(
      j['id'], j['name'], DateTime.parse(j['updatedAt']),
      [for (final e in j['elements'] ?? []) DesignElement.fromJson(e)])
    ..pages = j['pages'] ?? 1;
}

class Store extends ChangeNotifier {
  List<Project> projects = [];
  int accent = 0;
  String applied = '';
  bool onboarded = true;

  Project? get appliedProject =>
      projects.where((p) => p.id == applied).firstOrNull;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    accent = (p.getInt('accent') ?? 0).clamp(0, 2);
    applied = p.getString('applied') ?? '';
    onboarded = p.getBool('onboarded') ?? false;
    final raw = p.getString('projects');
    if (raw == null) return;
    try {
      projects = [for (final j in jsonDecode(raw)) Project.fromJson(j)];
    } catch (_) {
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
    await p.setString('applied', applied);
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

  Future<void> apply(String id) {
    applied = id;
    return _save();
  }

  Future<void> finishOnboarding() async {
    onboarded = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('onboarded', true);
  }

  Future<void> setAccent(int i) {
    accent = i;
    return _save();
  }
}
