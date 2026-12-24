import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Project {
  Project(this.id, this.name, this.updatedAt);
  final String id;
  String name;
  DateTime updatedAt;

  Map<String, dynamic> toJson() =>
      {'v': 1, 'id': id, 'name': name, 'updatedAt': updatedAt.toIso8601String()};

  static Project fromJson(Map<String, dynamic> j) =>
      Project(j['id'], j['name'], DateTime.parse(j['updatedAt']));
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

  Future<void> rename(Project x, String name) {
    x.name = name;
    x.updatedAt = DateTime.now();
    return _save();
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
