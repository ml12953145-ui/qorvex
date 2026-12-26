import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../studio/render.dart';
import 'config.dart';

BoxDecoration frost([double r = 22]) => BoxDecoration(
    color: Colors.black.withAlpha(140),
    borderRadius: BorderRadius.circular(r),
    border: Border.all(color: Colors.white24));

const gray = ColorFilter.matrix([
  .33, .59, .11, 0, 0, .33, .59, .11, 0, 0,
  .33, .59, .11, 0, 0, 0, 0, 0, 1, 0,
]);

class Home extends StatefulWidget {
  const Home({super.key, required this.openApps});
  final VoidCallback openApps;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<Map> apps = [];
  List<String> favorites = [];
  SharedPreferences? prefs;

  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    await launcher.load();
    final p = await SharedPreferences.getInstance();
    var list = <Map>[];
    try {
      list = await installedApps();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      prefs = p;
      apps = list;
      favorites = p.getStringList('home') ?? [];
    });
  }

  Map? find(String id) => apps.where((a) => a['package'] == id).firstOrNull;

  List<Map?> get grid {
    final chosen = [
      for (var i = 0; i < 8; i++)
        i < favorites.length ? find(favorites[i]) : null
    ];
    if (favorites.isEmpty) {
      for (var i = 0; i < 8 && i < apps.length; i++) {
        chosen[i] = apps[i];
      }
    }
    return chosen;
  }

  List<Map> get dock {
    final own = [for (final id in launcher.shownDock) find(id)].nonNulls;
    if (own.isNotEmpty) return own.take(4).toList();
    return [
      for (final key in ['dialer', 'messag', 'camera', 'chrome'])
        apps.where((a) => (a['package'] as String).contains(key)).firstOrNull
    ].nonNulls.toList();
  }

  Future<void> replace(int slot) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => ListView(children: [
        for (final a in apps)
          ListTile(
              title: Text(a['name'] as String),
              onTap: () => Navigator.pop(c, a['package'] as String)),
      ]),
    );
    if (id == null) return;
    final next = [for (final a in grid) a?['package'] as String? ?? ''];
    next[slot] = id;
    setState(() => favorites = next);
    await prefs?.setStringList('home', next);
  }

  Widget icon(Map a, {bool label = true, VoidCallback? long}) => InkWell(
        onTap: () => designChannel.invokeMethod('launch', a['package']),
        onLongPress: long,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 58,
            height: 58,
            padding: const EdgeInsets.all(9),
            decoration: frost(18),
            child: ColorFiltered(
                colorFilter: gray,
                child: Image.memory(a['icon'] as Uint8List,
                    gaplessPlayback: true)),
          ),
          if (label)
            Text(a['name'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11)),
        ]),
      );

  Widget weather() {
    var text = 'الطقس\nاسحب لصفحة الطقس';
    try {
      final now = jsonDecode(prefs!.getString('weather')!)['current'];
      text =
          '${(now['temperature_2m'] as num).round()}°\n${prefs!.getString('city')}';
    } catch (_) {}
    return Center(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.wb_cloudy, size: 36),
      const SizedBox(width: 8),
      Flexible(child: Text(text, style: const TextStyle(fontSize: 15))),
    ]));
  }

  Widget media(IconData i, String key) => IconButton(
      icon: Icon(i, size: 30),
      onPressed: () => designChannel.invokeMethod('media', key));

  Widget card(Widget child) => Expanded(
      child: Container(
          height: 104,
          padding: const EdgeInsets.all(8),
          decoration: frost(),
          child: child));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: launcher,
        builder: (context, _) => Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(14), children: [
              Row(children: [
                card(StreamBuilder(
                    stream: Stream.periodic(const Duration(seconds: 5)),
                    builder: (c, _) {
                      final now = DateTime.now();
                      return FittedBox(
                          child: Column(children: [
                        Text(
                            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                                fontSize: 46, fontWeight: FontWeight.bold)),
                        Text(MaterialLocalizations.of(c).formatMediumDate(now)),
                      ]));
                    })),
                const SizedBox(width: 10),
                card(weather()),
              ]),
              const SizedBox(height: 90),
              Container(
                decoration: frost(),
                padding: const EdgeInsets.all(8),
                child: Row(children: [
                  const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.black,
                      child: Icon(Icons.music_note, color: Colors.white)),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            media(Icons.skip_previous, 'prev'),
                            media(Icons.play_circle_fill, 'play'),
                            media(Icons.skip_next, 'next'),
                          ]),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: frost(30),
                child: TextField(
                  textInputAction: TextInputAction.search,
                  onSubmitted: (q) => designChannel.invokeMethod('openUrl',
                      Uri.https('www.google.com', '/search', {'q': q}).toString()),
                  decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'البحث هنا...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                          icon: const Icon(Icons.menu),
                          onPressed: () => Scaffold.of(context).openDrawer())),
                ),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.85,
                children: [
                  for (final (i, a) in grid.indexed)
                    a == null
                        ? IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () => replace(i))
                        : icon(a, long: () => replace(i)),
                ],
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final (i, a) in dock.indexed) ...[
                    if (i == 2) allApps(),
                    icon(a, label: false),
                  ],
                  if (dock.length < 3) allApps(),
                ]),
          ),
        ]),
      );

  Widget allApps() => InkWell(
      onTap: widget.openApps,
      child: Container(
          width: 58,
          height: 58,
          decoration: frost(29),
          child: const Icon(Icons.apps)));
}
