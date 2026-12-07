import 'package:material_ui/material_ui.dart';

import 'furniture.dart';
import 'furniture_catalog.dart';
import 'room_scene.dart';

import 'name_dialog.dart';
import 'room_drawer.dart';

class RoomEditor extends StatefulWidget {
  const RoomEditor({
    super.key,
    required this.name,
    required this.drawers,
    required this.dark,
    required this.onSave,
  });
  final String name;
  final List<RoomDrawer> drawers;
  final bool dark;
  final Future<bool> Function(String, List<RoomDrawer>) onSave;

  @override
  State<RoomEditor> createState() => _RoomEditorState();
}

class _RoomEditorState extends State<RoomEditor> {
  late final drawers = List.of(widget.drawers);
  late String name = widget.name;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) catalog();
    });
  }

  bool gridLocked = true;
  Offset snap(Offset p) =>
      Offset((p.dx * 8).round() / 8, (p.dy * 8).round() / 8);
  Future<void> catalog() async {
    final kind = await showModalBottomSheet<Furniture>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FurnitureCatalog(),
    );
    if (!mounted || kind == null) return;
    final name = await showNameDialog(
      context,
      'Add ${kind.label.toLowerCase()}',
      'Name',
      'Add',
      initial: kind.label,
    );
    if (!mounted || name == null) return;
    final cells = [
      for (var z in [3, 6, 1, 4, 7, 2, 5, 0, 8])
        for (var x in [4, 7, 1, 5, 2, 6, 3, 0, 8]) Offset(x / 8, z / 8),
    ];
    final position = cells.firstWhere(
      (p) => drawers.every((d) => (d.position - p).distance > .23),
      orElse: () => cells.firstWhere(
        (p) => drawers.every((d) => snap(d.position) != p),
        orElse: () => cells.first,
      ),
    );
    setState(() => drawers.add(RoomDrawer(name, position, [], kind)));
  }

  Future<void> editDrawer(int index) async {
    final d = drawers[index];
    final result = await showNameDialog(
      context,
      'Rename furniture',
      'Name',
      'Save',
      initial: d.name,
    );
    if (mounted && result != null) {
      setState(
        () => drawers[index] = RoomDrawer(result, d.position, d.items, d.kind),
      );
    }
  }

  Future<void> save() async {
    if (saving) return;
    setState(() => saving = true);
    final ok = await widget.onSave(name, drawers);
    if (!mounted) return;
    setState(() => saving = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Edit room'),
        actions: [
          TextButton(
            onPressed: saving ? null : save,
            child: const Text('Done'),
          ),
        ],
      ),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: saving,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                title: Text(name),
                trailing: IconButton(
                  tooltip: 'Rename room',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    final result = await showNameDialog(
                      context,
                      'Rename room',
                      'Room name',
                      'Save',
                      initial: name,
                    );
                    if (mounted && result != null) {
                      setState(() => name = result);
                    }
                  },
                ),
              ),
              RoomScene(
                drawers: List.of(drawers),
                dark: widget.dark,
                onDrawer: editDrawer,
                onDrop: (i) {
                  if (gridLocked) {
                    setState(() {
                      final d = drawers[i];
                      drawers[i] = RoomDrawer(
                        d.name,
                        snap(d.position),
                        d.items,
                        d.kind,
                      );
                    });
                  }
                },
                onMove: (i, delta) => setState(() {
                  final d = drawers[i];
                  final pos = d.position + delta;
                  drawers[i] = RoomDrawer(
                    d.name,
                    Offset(pos.dx.clamp(0, 1), pos.dy.clamp(0, 1)),
                    d.items,
                    d.kind,
                  );
                }),
              ),
              const Text('Drag furniture to move it. Tap to rename.'),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Snap to grid'),
                value: gridLocked,
                onChanged: (v) => setState(() => gridLocked = v),
              ),
              OutlinedButton.icon(
                onPressed: catalog,
                icon: const Icon(Icons.add),
                label: const Text('Add furniture'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
