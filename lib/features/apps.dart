import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const channel = MethodChannel('qorvex/apps');

class Apps extends StatefulWidget {
  const Apps({super.key});
  @override
  State<Apps> createState() => _AppsState();
}

class _AppsState extends State<Apps> with WidgetsBindingObserver {
  List<Map> apps = [];
  String query = '';
  String? message = 'جاري تحميل التطبيقات...';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  Future<void> load() async {
    try {
      final list = await channel.invokeListMethod<Map>('list');
      if (!mounted) return;
      setState(() {
        apps = list ?? [];
        message = apps.isEmpty ? 'لم يتم العثور على تطبيقات' : null;
      });
    } catch (_) {
      if (mounted) setState(() => message = 'تعذر قراءة التطبيقات');
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = apps
        .where((a) =>
            (a['name'] as String).toLowerCase().contains(query.toLowerCase()))
        .toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: InputDecoration(
            hintText: 'ابحث عن تطبيق',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'تعيين كشاشة رئيسية',
              icon: const Icon(Icons.home_filled),
              onPressed: () => channel.invokeMethod('homeSettings'),
            ),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
          ),
        ),
      ),
      if (message != null) Padding(
          padding: const EdgeInsets.all(24), child: Text(message!)),
      Expanded(
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, childAspectRatio: 0.75),
          itemCount: shown.length,
          itemBuilder: (_, i) {
            final a = shown[i];
            return InkWell(
              onTap: () => channel.invokeMethod('launch', a['package']),
              child: Column(children: [
                Image.memory(a['icon'] as Uint8List,
                    width: 52, height: 52, gaplessPlayback: true),
                const SizedBox(height: 6),
                Text(a['name'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12)),
              ]),
            );
          },
        ),
      ),
    ]);
  }
}
