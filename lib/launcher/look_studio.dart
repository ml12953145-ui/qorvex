import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config.dart';
import 'wallpaper.dart';

const iconStyles = [
  ('عادي', Icons.apps),
  ('آيفون 18 برو', Icons.phone_iphone),
  ('أندرويد 18', Icons.android),
  ('3D كاملة', Icons.view_in_ar),
  ('بارزة لبرة', Icons.layers),
];

void showLookStudio(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14141E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => const _Studio(),
    );

class _Studio extends StatefulWidget {
  const _Studio();
  @override
  State<_Studio> createState() => _StudioState();
}

class _StudioState extends State<_Studio> {
  int tab = 0;

  Widget sample(int style) {
    final colors = [0xFF22C55E, 0xFF1D5BFF, 0xFFEC4899, 0xFFFFC53D];
    final icons = [Icons.call, Icons.camera_alt, Icons.music_note, Icons.map];
    return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      for (var i = 0; i < 4; i++)
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Color(colors[i]),
            borderRadius: BorderRadius.circular(
                style == 1 ? 16 : style == 2 ? 26 : 14),
            border: style == 1
                ? Border.all(color: Colors.white54)
                : style == 2
                    ? Border.all(color: Colors.white, width: 2)
                    : null,
            boxShadow: [
              if (style == 3)
                const BoxShadow(
                    color: Colors.black87, offset: Offset(4, 6), blurRadius: 2),
              if (style == 4)
                const BoxShadow(
                    color: Colors.black, offset: Offset(0, 10), blurRadius: 14),
            ],
          ),
          child: Icon(icons[i], color: Colors.white),
        ),
    ]);
  }

  Widget wallGrid(String title, int start) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: .55,
            children: [
              for (var i = 0; i < 6; i++)
                InkWell(
                  onTap: () =>
                      launcher.change(() => launcher.wallpaper = start + i),
                  child: Container(
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: launcher.wallpaper == start + i
                                ? Colors.white
                                : Colors.white24,
                            width: launcher.wallpaper == start + i ? 2 : 1)),
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: wallPreview(start + i)),
                  ),
                ),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: launcher,
        builder: (_, __) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 14),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                    value: 0,
                    label: Text('الأيقونات'),
                    icon: Icon(Icons.grid_view)),
                ButtonSegment(
                    value: 1,
                    label: Text('الخلفيات'),
                    icon: Icon(Icons.wallpaper)),
              ],
              selected: {tab},
              onSelectionChanged: (s) => setState(() => tab = s.first),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: tab == 0
                    ? Column(children: [
                        for (var i = 0; i < iconStyles.length; i++)
                          Card(
                            color: launcher.iconStyle == i
                                ? const Color(0xFF2A2A3E)
                                : const Color(0xFF1B1B26),
                            child: ListTile(
                              leading: Icon(iconStyles[i].$2),
                              title: Text(iconStyles[i].$1),
                              subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: sample(i)),
                              trailing: launcher.iconStyle == i
                                  ? const Icon(Icons.check_circle,
                                      color: Colors.green)
                                  : null,
                              onTap: () =>
                                  launcher.change(() => launcher.iconStyle = i),
                            ),
                          ),
                      ])
                    : Column(children: [
                        wallGrid('خلفيات آيفون السوداء', 100),
                        wallGrid('خلفيات أندرويد 18', 106),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          icon: const Icon(Icons.photo_library),
                          label: const Text('خلفية من الاستوديو'),
                          onPressed: () async {
                            final path =
                                await const MethodChannel('qorvex/apps')
                                    .invokeMethod<String>('pickImage');
                            if (path != null) {
                              await launcher.change(() {
                                launcher.wallPath = path;
                                launcher.wallpaper = -1;
                              });
                            }
                          },
                        ),
                      ]),
              ),
            ),
          ]),
        ),
      );
}
