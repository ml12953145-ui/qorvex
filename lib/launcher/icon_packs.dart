import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config.dart';

const _channel = MethodChannel('qorvex/apps');

class IconPacks extends StatefulWidget {
  const IconPacks({super.key});
  @override
  State<IconPacks> createState() => _IconPacksState();
}

class _IconPacksState extends State<IconPacks> {
  List<Map> packs = [];
  String? current;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final found = await _channel.invokeListMethod<Map>('iconPacks');
    final chosen = await _channel.invokeMethod<String>('iconPack');
    if (!mounted) return;
    setState(() {
      packs = found ?? [];
      current = chosen;
      loading = false;
    });
  }

  Future<void> _pick(String? pack) async {
    setState(() => loading = true);
    await _channel.invokeMethod('setIconPack', pack);
    // Reload the apps so their icons come from the new pack.
    final apps = await _channel.invokeListMethod<Map>('list');
    if (apps != null) {
      launcher.apps = [
        for (final a in apps)
          {
            'label': a['name'],
            'package': a['package'],
            'icon': a['icon'],
            'category': a['category'],
          }
      ];
      await launcher.change(() {});
    }
    if (!mounted) return;
    setState(() {
      current = pack;
      loading = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('اتغيرت الأيقونات، ارجع للشاشة الرئيسية')));
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(children: [
      ListTile(
        leading: const Icon(Icons.apps),
        title: const Text('الأيقونات الأصلية'),
        trailing: current == null ? const Icon(Icons.check) : null,
        onTap: () => _pick(null),
      ),
      const Divider(),
      if (packs.isEmpty)
        const ListTile(
          title: Text('ما في حزم أيقونات مثبتة'),
          subtitle: Text('نزل حزمة أيقونات من المتجر وحتظهر هنا'),
        ),
      for (final p in packs)
        ListTile(
          leading: const Icon(Icons.palette_outlined),
          title: Text(p['name'] as String),
          subtitle: Text(p['package'] as String),
          trailing: current == p['package']
              ? const Icon(Icons.check)
              : null,
          onTap: () => _pick(p['package'] as String),
        ),
    ]);
  }
}
