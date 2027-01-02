import 'package:flutter/material.dart';
import '../core/prefs.dart';

class SettingsPage extends StatelessWidget {
  final Prefs prefs;
  final VoidCallback onChanged;
  const SettingsPage({super.key, required this.prefs, required this.onChanged});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListView(children: [
          _tile(context, Icons.home, 'الشاشة الرئيسية', _HomeSection(prefs, onChanged)),
          _tile(context, Icons.search, 'البحث', _SearchSection(prefs, onChanged)),
          _tile(context, Icons.gesture, 'الإيماءات', _GestureSection(prefs, onChanged)),
          _tile(context, Icons.palette, 'المظهر', _AppearanceSection(prefs, onChanged)),
          _tile(context, Icons.info, 'حول', const _AboutSection()),
        ]),
      );

  Widget _tile(BuildContext c, IconData icon, String title, Widget page) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => page)),
      );
}

/// One shell for every preview, sized like the search preview.
class _Shell extends StatelessWidget {
  final Widget child;
  const _Shell({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        height: 380,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A1650), Color(0xFF0B0620)],
          ),
          border: Border.all(color: const Color(0x33FFFFFF)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 16), child: child),
        ),
      );
}

const _apps = [
  ('واتساب', Color(0xFF25D366), Icons.chat),
  ('فيسبوك', Color(0xFF1877F2), Icons.facebook),
  ('يوتيوب', Color(0xFFFF0000), Icons.play_arrow),
  ('الكاميرا', Color(0xFF5E5CE6), Icons.camera_alt),
  ('الصور', Color(0xFFFF9500), Icons.photo),
  ('الإعدادات', Color(0xFF8E8E93), Icons.settings),
  ('الخرائط', Color(0xFF34C759), Icons.map),
  ('الموسيقى', Color(0xFFFC3C44), Icons.music_note),
  ('الملفات', Color(0xFF0A84FF), Icons.folder),
  ('الساعة', Color(0xFF1C1C1E), Icons.schedule),
  ('الطقس', Color(0xFF64D2FF), Icons.wb_sunny),
  ('المتجر', Color(0xFF30D158), Icons.shopping_bag),
];

class _Grid extends StatelessWidget {
  final int columns;
  final double iconSize;
  final bool showLabels;
  const _Grid({required this.columns, required this.iconSize, required this.showLabels});

  @override
  Widget build(BuildContext context) => GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _apps.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns, mainAxisSpacing: 14, crossAxisSpacing: 10, childAspectRatio: .82),
        itemBuilder: (_, i) => Column(children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
                color: _apps[i].$2, borderRadius: BorderRadius.circular(iconSize * .28)),
            child: Icon(_apps[i].$3, color: Colors.white, size: iconSize * .55),
          ),
          if (showLabels) ...[
            const SizedBox(height: 5),
            Text(_apps[i].$1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: Colors.white)),
          ],
        ]),
      );
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) => Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0x26FFFFFF),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x33FFFFFF)),
        ),
        child: const Row(children: [
          Icon(Icons.search, color: Colors.white70, size: 20),
          SizedBox(width: 10),
          Text('ابحث عن تطبيق', style: TextStyle(color: Colors.white70, fontSize: 13)),
        ]),
      );
}

class _Section extends StatelessWidget {
  final String title;
  final Widget preview;
  final List<Widget> children;
  const _Section({required this.title, required this.preview, required this.children});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
            padding: const EdgeInsets.all(16),
            children: [preview, const SizedBox(height: 20), ...children]),
      );
}

class _HomeSection extends StatefulWidget {
  final Prefs prefs;
  final VoidCallback onChanged;
  const _HomeSection(this.prefs, this.onChanged);
  @override
  State<_HomeSection> createState() => _HomeSectionState();
}

class _HomeSectionState extends State<_HomeSection> {
  Prefs get p => widget.prefs;
  void _set(VoidCallback f) => setState(() { f(); p.save(); widget.onChanged(); });

  @override
  Widget build(BuildContext context) => _Section(
        title: 'الشاشة الرئيسية',
        preview: _Shell(
            child: _Grid(columns: p.columns, iconSize: p.iconSize, showLabels: p.showLabels)),
        children: [
          ListTile(title: const Text('أعمدة الشبكة'), trailing: Text('${p.columns}')),
          Slider(
              value: p.columns.toDouble(), min: 3, max: 6, divisions: 3,
              onChanged: (v) => _set(() => p.columns = v.round())),
          ListTile(title: const Text('حجم الأيقونة'), trailing: Text('${p.iconSize.round()}')),
          Slider(
              value: p.iconSize, min: 40, max: 72,
              onChanged: (v) => _set(() => p.iconSize = v)),
          SwitchListTile(
              title: const Text('إظهار الأسماء'),
              value: p.showLabels,
              onChanged: (v) => _set(() => p.showLabels = v)),
        ],
      );
}

class _SearchSection extends StatefulWidget {
  final Prefs prefs;
  final VoidCallback onChanged;
  const _SearchSection(this.prefs, this.onChanged);
  @override
  State<_SearchSection> createState() => _SearchSectionState();
}

class _SearchSectionState extends State<_SearchSection> {
  Prefs get p => widget.prefs;
  void _set(VoidCallback f) => setState(() { f(); p.save(); widget.onChanged(); });

  @override
  Widget build(BuildContext context) => _Section(
        title: 'البحث',
        preview: _Shell(
          child: Column(children: [
            if (!p.searchAtBottom) ...[const _SearchBar(), const SizedBox(height: 18)],
            Expanded(child: _Grid(columns: 4, iconSize: 52, showLabels: p.showLabels)),
            if (p.searchAtBottom) ...[const SizedBox(height: 18), const _SearchBar()],
          ]),
        ),
        children: [
          SwitchListTile(
              title: const Text('شريط البحث تحت'),
              value: p.searchAtBottom,
              onChanged: (v) => _set(() => p.searchAtBottom = v)),
        ],
      );
}

class _GestureSection extends StatelessWidget {
  final Prefs prefs;
  final VoidCallback onChanged;
  const _GestureSection(this.prefs, this.onChanged);
  @override
  Widget build(BuildContext context) => _Section(
        title: 'الإيماءات',
        preview: const _Shell(child: Center(
            child: Icon(Icons.swipe_up, color: Colors.white70, size: 64))),
        children: const [
          ListTile(leading: Icon(Icons.swipe_up), title: Text('السحب لفوق'), subtitle: Text('فتح درج التطبيقات')),
          ListTile(leading: Icon(Icons.swipe_down), title: Text('السحب لتحت'), subtitle: Text('فتح البحث')),
        ],
      );
}

class _AppearanceSection extends StatelessWidget {
  final Prefs prefs;
  final VoidCallback onChanged;
  const _AppearanceSection(this.prefs, this.onChanged);
  @override
  Widget build(BuildContext context) => _Section(
        title: 'المظهر',
        preview: _Shell(
            child: _Grid(columns: prefs.columns, iconSize: prefs.iconSize, showLabels: prefs.showLabels)),
        children: const [
          ListTile(leading: Icon(Icons.dark_mode), title: Text('الوضع الليلي')),
          ListTile(leading: Icon(Icons.wallpaper), title: Text('الخلفية')),
        ],
      );
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: Text('QORVEX LAUNCHER')),
      );
}
