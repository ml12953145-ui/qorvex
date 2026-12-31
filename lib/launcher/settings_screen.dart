import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'config.dart';
import 'themes.dart';
import 'wallpaper.dart';

const _channel = MethodChannel('qorvex/apps');

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('إعدادات التطبيق')),
        body: ListenableBuilder(
          listenable: launcher,
          builder: (_, __) => ListView(children: [
            _section(context, 'الشكل والمظهر', Icons.palette_outlined,
                const _Appearance()),
            _section(context, 'الأيقونات', Icons.apps, const _Icons()),
            _section(context, 'حزم الأيقونات', Icons.style_outlined,
                const _IconPacks()),
            _section(context, 'السمات والخلفية', Icons.wallpaper,
                const _Themes()),
            _section(context, 'الشريط السفلي', Icons.view_column_outlined,
                const _Dock()),
            _section(context, 'المجلدات', Icons.folder_outlined,
                const _Folders()),
            _section(context, 'درج التطبيقات', Icons.grid_view, const _Drawer()),
            _section(context, 'الإبداع', Icons.auto_awesome_outlined,
                const _Creativity()),
            _section(context, 'النسخ الاحتياطي', Icons.backup_outlined,
                const _Backup()),
          ]),
        ),
      );

  Widget _section(BuildContext context, String title, IconData icon, Widget page) =>
      ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => Scaffold(
                      appBar: AppBar(title: Text(title)),
                      body: ListenableBuilder(
                          listenable: launcher,
                          builder: (_, __) => page),
                    ))),
      );
}

Widget _choice(String label, List<String> options, int value,
        ValueChanged<int> onPick) =>
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < options.length; i++)
            ChoiceChip(
                label: Text(options[i]),
                selected: value == i,
                onSelected: (_) => onPick(i)),
        ]),
      ]),
    );

Widget _slider(String label, double value, double min, double max,
        ValueChanged<double> onChanged) =>
    ListTile(
      title: Text(label),
      subtitle: Slider(
          value: value.clamp(min, max), min: min, max: max, onChanged: onChanged),
    );

Widget _colors(String label, int value, ValueChanged<int> onPick) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (var i = 0; i < palette.length; i++)
            GestureDetector(
              onTap: () => onPick(i),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                    color: palette[i],
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: value == i ? Colors.white : Colors.transparent,
                        width: 3)),
              ),
            ),
        ]),
      ]),
    );

class _Appearance extends StatelessWidget {
  const _Appearance();
  @override
  Widget build(BuildContext context) => ListView(children: [
        _slider('عدد الأعمدة', launcher.columns.toDouble(), 3, 6,
            (v) => launcher.change(() => launcher.columns = v.round())),
        _slider('حجم الأيقونة', launcher.size, 36, 56,
            (v) => launcher.change(() => launcher.size = v)),
        SwitchListTile(
            title: const Text('إظهار الأسماء'),
            value: launcher.labels,
            onChanged: (v) => launcher.change(() => launcher.labels = v)),
        _slider('حجم الاسم', launcher.labelSize, 9, 15,
            (v) => launcher.change(() => launcher.labelSize = v)),
        _choice('الخط', fonts, launcher.font,
            (i) => launcher.change(() => launcher.font = i)),
        _choice('تأثير تمرير الصفحات',
            const ['بدون', 'موجة', 'تكبير', 'ميلان'], launcher.effect,
            (i) => launcher.change(() => launcher.effect = i)),
        SwitchListTile(
            title: const Text('التمرير الأفقي'),
            value: launcher.horizontal,
            onChanged: (v) => launcher.change(() => launcher.horizontal = v)),
      ]);
}

class _Icons extends StatelessWidget {
  const _Icons();
  @override
  Widget build(BuildContext context) => ListView(children: [
        _choice('شكل الأيقونة', iconShapes, launcher.shape,
            (i) => launcher.change(() => launcher.shape = i)),
        _slider('الاستدارة', launcher.radius, 0, 0.5,
            (v) => launcher.change(() => launcher.radius = v)),
        _slider('سمك الإطار', launcher.border, 0, 4,
            (v) => launcher.change(() => launcher.border = v)),
        _colors('لون الإطار', launcher.borderColor - 1,
            (i) => launcher.change(() => launcher.borderColor = i + 1)),
        _slider('التوهج', launcher.glow, 0, 14,
            (v) => launcher.change(() => launcher.glow = v)),
        _slider('تصغير الأيقونة داخل الخلفية', launcher.inset, 0, 0.2,
            (v) => launcher.change(() => launcher.inset = v)),
        _choice('خلفية الأيقونة', backdrops, launcher.backdrop,
            (i) => launcher.change(() => launcher.backdrop = i)),
      ]);
}

class _IconPacks extends StatefulWidget {
  const _IconPacks();
  @override
  State<_IconPacks> createState() => _IconPacksState();
}

class _IconPacksState extends State<_IconPacks> {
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
          trailing: current == p['package'] ? const Icon(Icons.check) : null,
          onTap: () => _pick(p['package'] as String),
        ),
    ]);
  }
}

class _Themes extends StatelessWidget {
  const _Themes();

  Future<void> _pickWallpaper() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image);
    final path = r?.files.single.path;
    if (path != null) {
      await launcher.change(() {
        launcher.wallPath = path;
        launcher.wallpaper = -1;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListView(children: [
        const ListTile(title: Text('السمات الجاهزة')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < themes.length; i++)
              ActionChip(
                  label: Text(themes[i].name),
                  onPressed: () => applyTheme(i)),
          ]),
        ),
        const Divider(),
        const ListTile(title: Text('دمج الألوان المتراكب')),
        _colors('اللون الأول', launcher.blend1,
            (i) => launcher.change(() => launcher.blend1 = i)),
        _colors('اللون الثاني', launcher.blend2,
            (i) => launcher.change(() => launcher.blend2 = i)),
        _slider('نسبة الدمج', launcher.blendMix, 0, 1,
            (v) => launcher.change(() => launcher.blendMix = v)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(colors: [
                Color.lerp(palette[launcher.blend1], palette[launcher.blend2],
                    launcher.blendMix)!,
                palette[launcher.blend2],
              ]),
            ),
          ),
        ),
        ListTile(
          title: const Text('تطبيق الدمج على الشريط والأيقونات'),
          trailing: const Icon(Icons.check),
          onTap: () => launcher.change(() {
            launcher.dockBg = 2;
            launcher.dockColor = launcher.blend1;
            launcher.dockColor2 = launcher.blend2;
            launcher.borderColor = launcher.blend2 + 1;
          }),
        ),
        const Divider(),
        const ListTile(title: Text('الخلفية')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < gradients.length; i++)
              GestureDetector(
                onTap: () => launcher.change(() => launcher.wallpaper = i + 1),
                child: Container(
                    width: 52, height: 84,
                    decoration: BoxDecoration(
                        gradient: gradientOf(gradients[i]),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: launcher.wallpaper == i + 1
                                ? Colors.white
                                : Colors.transparent,
                            width: 3))),
              ),
            for (var i = 0; i < 8; i++)
              ActionChip(
                  label: Text('رسم ${i + 1}'),
                  onPressed: () =>
                      launcher.change(() => launcher.wallpaper = 12 + i)),
          ]),
        ),
        ListTile(
            title: const Text('صورة من الهاتف'),
            leading: const Icon(Icons.image_outlined),
            onTap: _pickWallpaper),
        ListTile(
            title: const Text('بدون خلفية'),
            onTap: () => launcher.change(() => launcher.wallpaper = 0)),
        _choice('حركة الخلفية', wallAnims, launcher.wallAnim,
            (i) => launcher.change(() => launcher.wallAnim = i)),
        _slider('سرعة الحركة', launcher.wallSpeed, 0.2, 2,
            (v) => launcher.change(() => launcher.wallSpeed = v)),
        _slider('تعتيم الخلفية', launcher.dim, 0, 0.8,
            (v) => launcher.change(() => launcher.dim = v)),
        _slider('تمويه الخلفية', launcher.blur, 0, 15,
            (v) => launcher.change(() => launcher.blur = v)),
      ]);
}

class _Dock extends StatelessWidget {
  const _Dock();

  Future<void> _pickPicture() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image);
    final path = r?.files.single.path;
    if (path != null) {
      await launcher.change(() {
        launcher.dockPath = path;
        launcher.dockBg = 3;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListView(children: [
        SwitchListTile(
            title: const Text('إظهار الشريط'),
            value: launcher.dockOn,
            onChanged: (v) => launcher.change(() => launcher.dockOn = v)),
        SwitchListTile(
            title: const Text('الشريط الذكي حسب وقت اليوم'),
            value: launcher.smartDock,
            onChanged: (v) => launcher.change(() => launcher.smartDock = v)),
        _slider('عدد التطبيقات', launcher.dockMax.toDouble(), 3, 6,
            (v) => launcher.change(() => launcher.dockMax = v.round())),
        const Divider(),
        _choice('خلفية الشريط',
            const ['بدون', 'لون', 'دمج لونين', 'صورة شفافة'], launcher.dockBg,
            (i) => launcher.change(() => launcher.dockBg = i)),
        if (launcher.dockBg == 1 || launcher.dockBg == 2)
          _colors('لون الشريط', launcher.dockColor,
              (i) => launcher.change(() => launcher.dockColor = i)),
        if (launcher.dockBg == 2)
          _colors('اللون الثاني', launcher.dockColor2,
              (i) => launcher.change(() => launcher.dockColor2 = i)),
        if (launcher.dockBg == 3)
          ListTile(
              title: const Text('اختيار صورة الشريط'),
              leading: launcher.dockPath.isEmpty
                  ? const Icon(Icons.image_outlined)
                  : Image.file(File(launcher.dockPath),
                      width: 40, height: 40, fit: BoxFit.cover),
              onTap: _pickPicture),
        _slider('شفافية الشريط', launcher.dockOpacity, 0, 1,
            (v) => launcher.change(() => launcher.dockOpacity = v)),
        _slider('استدارة الشريط', launcher.dockRadius, 0, 40,
            (v) => launcher.change(() => launcher.dockRadius = v)),
        const Divider(),
        const ListTile(title: Text('تطبيقات الشريط')),
        for (final a in launcher.apps)
          CheckboxListTile(
            title: Text(a['label'] as String),
            value: launcher.dock.contains(a['package']),
            onChanged: (v) => launcher.change(() {
              if (v == true) {
                launcher.dock.add(a['package'] as String);
              } else {
                launcher.dock.remove(a['package']);
              }
            }),
          ),
      ]);
}

class _Folders extends StatelessWidget {
  const _Folders();
  @override
  Widget build(BuildContext context) => ListView(children: [
        ListTile(
          title: const Text('تنظيم التطبيقات في مجلدات ذكية'),
          subtitle: const Text('حسب نوع التطبيق، والأكثر استخداماً أولاً'),
          trailing: const Icon(Icons.auto_fix_high),
          onTap: () async {
            final n = await launcher.organize();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(n == 0
                      ? 'ما في تطبيقات جديدة تتنظم'
                      : 'اتنظم $n تطبيق')));
            }
          },
        ),
        if (launcher.previous != null)
          ListTile(
            title: const Text('إلغاء آخر تنظيم'),
            leading: const Icon(Icons.undo),
            onTap: launcher.undo,
          ),
        _slider('أعمدة المجلد', launcher.folderColumns.toDouble(), 2, 4,
            (v) => launcher.change(() => launcher.folderColumns = v.round())),
        _choice('حركة فتح وإغلاق المجلد',
            const ['تكبير', 'انزلاق', 'دوران', 'موجة', 'انفجار نجوم'],
            launcher.folderAnim,
            (i) => launcher.change(() => launcher.folderAnim = i)),
        const Divider(),
        for (final name in launcher.folders.keys)
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(name),
            subtitle: Text('${launcher.folders[name]!.length} تطبيق'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () =>
                  launcher.change(() => launcher.folders.remove(name)),
            ),
            onTap: () async {
              final c = TextEditingController(text: name);
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('اسم المجلد'),
                  content: TextField(controller: c, autofocus: true),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('إلغاء')),
                    TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('حفظ')),
                  ],
                ),
              );
              if (ok == true && c.text.trim().isNotEmpty) {
                await launcher.change(() {
                  launcher.folders[c.text.trim()] =
                      launcher.folders.remove(name)!;
                });
              }
            },
          ),
      ]);
}

class _Drawer extends StatelessWidget {
  const _Drawer();
  @override
  Widget build(BuildContext context) => ListView(children: [
        SwitchListTile(
            title: const Text('فتح لوحة المفاتيح تلقائياً'),
            value: launcher.keyboard,
            onChanged: (v) => launcher.change(() => launcher.keyboard = v)),
        SwitchListTile(
            title: const Text('صف الأكثر استخداماً'),
            value: launcher.topUsed,
            onChanged: (v) => launcher.change(() => launcher.topUsed = v)),
        _choice('ترتيب التطبيقات',
            const ['أبجدي', 'حسب وقت اليوم', 'الأكثر استخداماً'],
            launcher.sortMode,
            (i) => launcher.change(() => launcher.sortMode = i)),
        ListTile(
            title: const Text('مسح سجل الاستخدام'),
            onTap: launcher.clearUses),
        const Divider(),
        const ListTile(title: Text('التطبيقات المخفية')),
        for (final id in launcher.hidden)
          ListTile(
            title: Text(id),
            trailing: const Icon(Icons.visibility_outlined),
            onTap: () => launcher.change(() => launcher.hidden.remove(id)),
          ),
      ]);
}

class _Creativity extends StatelessWidget {
  const _Creativity();
  @override
  Widget build(BuildContext context) => ListView(children: [
        const ListTile(
          title: Text('تصميماتك'),
          subtitle: Text('احفظ شكلك الحالي كتصميم وشاركو، أو الصق تصميم جاك'),
        ),
        ListTile(
          title: const Text('نسخ التصميم الحالي'),
          leading: const Icon(Icons.copy_outlined),
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: launcher.export()));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('اتنسخ التصميم')));
            }
          },
        ),
        ListTile(
          title: const Text('لصق تصميم وتطبيقه'),
          leading: const Icon(Icons.paste_outlined),
          onTap: () async {
            final data = await Clipboard.getData('text/plain');
            final ok = data?.text != null &&
                await launcher.restore(data!.text!);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok ? 'اتطبق التصميم' : 'التصميم ما صالح')));
            }
          },
        ),
      ]);
}

class _Backup extends StatelessWidget {
  const _Backup();
  @override
  Widget build(BuildContext context) => ListView(children: [
        ListTile(
          title: const Text('تصدير النسخة الاحتياطية'),
          leading: const Icon(Icons.upload_outlined),
          onTap: () =>
              Clipboard.setData(ClipboardData(text: launcher.export())),
        ),
        ListTile(
          title: const Text('استيراد نسخة احتياطية'),
          leading: const Icon(Icons.download_outlined),
          onTap: () async {
            final data = await Clipboard.getData('text/plain');
            if (data?.text != null) await launcher.restore(data!.text!);
          },
        ),
      ]);
}
