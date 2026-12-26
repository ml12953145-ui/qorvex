import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/store.dart';
import '../studio/render.dart';
import 'projects.dart';

const panel = Color(0xFF17171C), purple = Color(0xFF8B5CF6);

class Editor extends StatefulWidget {
  const Editor({super.key, required this.store, required this.project});
  final Store store;
  final Project project;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  DesignElement? sel;
  final undoStack = <String>[], redoStack = <String>[];
  bool preview = false;
  double baseW = 0, baseH = 0, baseTurn = 0;
  bool grid = false;

  List<DesignElement> get items => widget.project.elements;
  String snap() => jsonEncode([for (final e in items) e.toJson()]);
  void mark() {
    undoStack.add(snap());
    redoStack.clear();
  }

  void save() => widget.store.touch(widget.project);
  void change(VoidCallback f) {
    mark();
    setState(f);
    save();
  }

  void travel(List<String> from, List<String> to) {
    if (from.isEmpty) return;
    to.add(snap());
    setState(() {
      items
        ..clear()
        ..addAll([
          for (final j in jsonDecode(from.removeLast()))
            DesignElement.fromJson(j)
        ]);
      sel = null;
    });
    save();
  }

  void add(DesignElement e) => change(() {
        items.add(e);
        sel = e;
      });

  Future<void> pick(String type) async {
    if (type == 'text') {
      final t = await askName(context, '', 'النص');
      if (t != null) add(DesignElement('text', text: t));
    } else if (type == 'image') {
      final path = await const MethodChannel('qorvex/apps')
          .invokeMethod<String>('pickImage', 'el_');
      if (path != null && mounted) add(DesignElement('image', text: path));
    } else if (type == 'app') {
      final apps = await installedApps();
      if (!mounted) return;
      final id = await showDialog<String>(
        context: context,
        builder: (c) => SimpleDialog(title: const Text('اختر تطبيقاً'), children: [
          for (final a in apps)
            SimpleDialogOption(
                onPressed: () => Navigator.pop(c, a['package'] as String),
                child: Text(a['name'] as String)),
        ]),
      );
      if (id != null) add(DesignElement('app', text: id, size: 0.18));
    } else {
      add(DesignElement(type, size: type == 'bar' ? 0.7 : 0.5));
    }
  }

  Widget slide(String label, double value, double min, double max,
          void Function(double) set) =>
      Row(children: [
        SizedBox(width: 62, child: Text(label)),
        Expanded(
          child: Slider(
              min: min,
              max: max,
              value: value.clamp(min, max),
              onChangeStart: (_) => mark(),
              onChanged: (v) => setState(() => set(v)),
              onChangeEnd: (_) => save()),
        ),
      ]);

  Widget tool(IconData icon, String label, VoidCallback? f) => InkWell(
        onTap: f,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Opacity(
            opacity: f == null ? 0.35 : 1,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon),
              Text(label, style: const TextStyle(fontSize: 11)),
            ]),
          ),
        ),
      );

  Widget canvas() {
    final screen = MediaQuery.sizeOf(context);
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFF8A8A96), width: 2)),
      child: AspectRatio(
        aspectRatio: screen.shortestSide / screen.longestSide,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: LayoutBuilder(builder: (_, box) {
            final w = box.maxWidth, h = box.maxHeight;
            return GestureDetector(
              onTap: () => setState(() => sel = null),
              child: ColoredBox(
                color: const Color(0xFF101014),
                child: Stack(children: [
                  if (grid)
                    const Positioned.fill(
                        child: GridPaper(
                            color: Colors.white12,
                            divisions: 1,
                            subdivisions: 1,
                            interval: 24)),
                  for (final e in items)
                    if (!e.hidden)
                      Positioned(
                        key: ObjectKey(e),
                        left: e.x * w,
                        top: e.y * h,
                        child: GestureDetector(
                          onTap: () => setState(() => sel = e),
                          onScaleStart: (_) {
                            setState(() => sel = e);
                            mark();
                            baseW = e.size;
                            baseH = e.h;
                            baseTurn = e.turn;
                          },
                          onScaleUpdate: (d) {
                            if (e.locked) return;
                            setState(() {
                              e.x += d.focalPointDelta.dx / w;
                              e.y += d.focalPointDelta.dy / h;
                              e.x = e.x.clamp(-0.3, 0.95);
                              e.y = e.y.clamp(-0.2, 0.95);
                              if (d.pointerCount > 1) {
                                e.size = (baseW * d.scale).clamp(0.05, 1.5);
                                e.h = (baseH * d.scale).clamp(0.05, 2.5);
                                e.turn = baseTurn + d.rotation;
                              }
                            });
                          },
                          onScaleEnd: (_) => save(),
                          child: DecoratedBox(
                            position: DecorationPosition.foreground,
                            decoration: BoxDecoration(
                                border: e == sel && !preview
                                    ? Border.all(color: purple, width: 1.5)
                                    : null),
                            child: drawElement(e, w),
                          ),
                        ),
                      ),
                ]),
              ),
            );
          }),
        ),
      ),
    );
  }

  static const names = {
    'text': ('نص', Icons.text_fields),
    'image': ('صورة', Icons.image),
    'clock': ('ساعة', Icons.schedule),
    'box': ('مربع', Icons.square_rounded),
    'circle': ('دائرة', Icons.circle),
    'triangle': ('مثلث', Icons.change_history),
    'star': ('نجمة', Icons.star),
    'hexagon': ('سداسي', Icons.hexagon),
    'date': ('تاريخ', Icons.calendar_today),
    'weather': ('طقس', Icons.wb_sunny),
    'battery': ('بطارية', Icons.battery_full),
    'bar': ('شريط', Icons.linear_scale),
    'app': ('تطبيق', Icons.apps),
  };

  Widget frame(String title, Widget child) => Container(
        margin: const EdgeInsets.all(4),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF2C2C35))),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(children: [
            Padding(padding: const EdgeInsets.all(6), child: Text(title)),
            Expanded(
                child: Material(type: MaterialType.transparency, child: child)),
          ]),
        ),
      );

  Widget libraryPanel() => frame(
        'العناصر',
        ListView(children: [
          for (final entry in names.entries)
            tool(entry.value.$2, entry.value.$1, () => pick(entry.key)),
          tool(Icons.newspaper, 'أخبار', null),
          tool(Icons.music_note, 'موسيقى', null),
          tool(Icons.movie, 'فيديو', null),
        ]),
      );

  Widget layersPanel() => frame(
        'الطبقات',
        ListView(children: [
          for (final e in items.reversed)
            Container(
              margin: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                  color: e == sel ? purple.withAlpha(70) : Colors.white10,
                  borderRadius: BorderRadius.circular(10)),
              child: Column(children: [
                InkWell(
                  onTap: () => setState(() => sel = e),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Row(children: [
                      Icon(names[e.type]?.$2 ?? Icons.layers, size: 16),
                      const SizedBox(width: 4),
                      Expanded(
                          child: Text(
                              e.type == 'text'
                                  ? e.text
                                  : names[e.type]?.$1 ?? e.type,
                              maxLines: 1,
                              style: const TextStyle(fontSize: 11))),
                    ]),
                  ),
                ),
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      InkWell(
                          onTap: () => change(() => e.hidden = !e.hidden),
                          child: Icon(
                              e.hidden
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              size: 18)),
                      InkWell(
                          onTap: () {
                            final i = items.indexOf(e);
                            if (i < items.length - 1) {
                              change(() =>
                                  items.insert(i + 1, items.removeAt(i)));
                            }
                          },
                          child: const Icon(Icons.arrow_upward, size: 18)),
                      InkWell(
                          onTap: () {
                            final i = items.indexOf(e);
                            if (i > 0) {
                              change(() =>
                                  items.insert(i - 1, items.removeAt(i)));
                            }
                          },
                          child: const Icon(Icons.arrow_downward, size: 18)),
                    ]),
              ]),
            ),
        ]),
      );

  Widget properties() {
    final e = sel;
    return frame(
      'خصائص العنصر',
      e == null
          ? const Center(child: Text('حدد عنصراً'))
          : ListView(padding: const EdgeInsets.all(6), children: [
              slide('X', e.x, -0.3, 0.95, (v) => e.x = v),
              slide('Y', e.y, -0.2, 0.95, (v) => e.y = v),
              slide('العرض', e.size, 0.05, 1.5, (v) => e.size = v),
              slide('الارتفاع', e.h, 0.05, 2.5, (v) => e.h = v),
              slide('الدوران', e.turn, -3.15, 3.15, (v) => e.turn = v),
              slide('الشفافية', e.opacity, 0.05, 1, (v) => e.opacity = v),
              SwitchListTile(
                  dense: true,
                  title: const Text('الظل'),
                  value: e.shadow,
                  onChanged: (v) => change(() => e.shadow = v)),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < palette.length; i++)
                  GestureDetector(
                      onTap: () => change(() => e.color = i),
                      child: CircleAvatar(
                          radius: 11, backgroundColor: palette[i])),
              ]),
            ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = sel;
    VoidCallback? on(void Function(DesignElement) f) =>
        e == null ? null : () => f(e);
    return Theme(
      data: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: purple,
          scaffoldBackgroundColor: const Color(0xFF0B0B0E)),
      child: Scaffold(
        appBar: AppBar(
            titleSpacing: 0,
            title: const Text('Creative Studio',
                style: TextStyle(fontSize: 16)),
            actions: [
              tool(preview ? Icons.edit : Icons.visibility, 'المعاينة',
                  () => setState(() {
                        preview = !preview;
                        sel = null;
                      })),
              tool(Icons.save, 'الحفظ', () {
                save();
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم الحفظ')));
              }),
              FilledButton(
                  onPressed: () async {
                    await widget.store.apply(widget.project.id);
                    if (context.mounted) {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    }
                  },
                  child: const Text('تطبيق')),
              const SizedBox(width: 6),
            ]),
        body: SafeArea(
          child: Column(children: [
            if (!preview)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                tool(
                    Icons.undo,
                    'تراجع',
                    undoStack.isEmpty
                        ? null
                        : () => travel(undoStack, redoStack)),
                tool(
                    Icons.redo,
                    'إعادة',
                    redoStack.isEmpty
                        ? null
                        : () => travel(redoStack, undoStack)),
                tool(Icons.grid_4x4, 'الشبكة',
                    () => setState(() => grid = !grid)),
              ]),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(children: [
                  if (!preview) SizedBox(width: 72, child: libraryPanel()),
                  Expanded(
                      child: Align(
                          alignment: Alignment.topCenter, child: canvas())),
                  if (!preview) SizedBox(width: 86, child: layersPanel()),
                ]),
              ),
            ),
            if (!preview && e != null)
              SizedBox(height: 170, child: properties()),
            if (!preview)
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                tool(Icons.align_horizontal_center, 'توسيط',
                    on((e) => change(() => e.x = (1 - e.size) / 2))),
                tool(
                    Icons.copy,
                    'نسخ',
                    on((e) => add(DesignElement.fromJson(e.toJson())
                      ..x += 0.04
                      ..y += 0.03))),
                tool(
                    Icons.delete_outline,
                    'حذف',
                    on((e) => change(() {
                          items.remove(e);
                          sel = null;
                        }))),
                tool(e?.locked == true ? Icons.lock : Icons.lock_open, 'قفل',
                    on((e) => change(() => e.locked = !e.locked))),
                tool(Icons.visibility_off, 'إخفاء',
                    on((e) => change(() => e.hidden = !e.hidden))),
              ]),
          ]),
        ),
      ),
    );
  }
}
