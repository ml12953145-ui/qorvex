import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../studio/render.dart';

final badges = ValueNotifier<Set<String>>({});

class MediaCard extends StatefulWidget {
  const MediaCard({super.key});
  @override
  State<MediaCard> createState() => _MediaCardState();
}

class _MediaCardState extends State<MediaCard> {
  Map info = {};
  Timer? timer;

  @override
  void initState() {
    super.initState();
    read();
    timer = Timer.periodic(const Duration(seconds: 2), (_) => read());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> read() async {
    try {
      final m = await designChannel.invokeMapMethod('nowPlaying') ?? {};
      if (!mounted) return;
      badges.value = Set<String>.from(m['badges'] ?? []);
      setState(() => info = m);
    } catch (_) {}
  }

  Widget button(IconData i, String key) => IconButton(
      icon: Icon(i, size: 32),
      onPressed: () async {
        await designChannel.invokeMethod(
            info['title'] == null && key == 'play' ? 'openMusic' : 'media',
            key);
        await read();
      });

  @override
  Widget build(BuildContext context) {
    final art = info['art'] as Uint8List?;
    final duration = (info['duration'] ?? 0) as int;
    return Column(children: [
      Row(children: [
        ClipOval(
            child: art == null
                ? const CircleAvatar(radius: 30, child: Icon(Icons.music_note))
                : Image.memory(art,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    gaplessPlayback: true)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(children: [
            Text(info['title'] ?? 'لا توجد أغنية',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(info['artist'] ?? 'اضغط تشغيل لفتح المشغل',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            Row(
                textDirection: TextDirection.ltr,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  button(Icons.skip_previous, 'prev'),
                  button(
                      info['playing'] == true
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_fill,
                      'play'),
                  button(Icons.skip_next, 'next'),
                ]),
          ]),
        ),
      ]),
      if (duration > 0)
        LinearProgressIndicator(
            value: ((info['position'] ?? 0) / duration).clamp(0.0, 1.0),
            color: Colors.white),
      if (info['access'] == false)
        TextButton(
            onPressed: () => designChannel.invokeMethod('mediaSettings'),
            child: const Text('فعّل الإذن لعرض اسم الأغنية وصورتها')),
    ]);
  }
}
