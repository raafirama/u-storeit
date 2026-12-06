import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'name_dialog.dart';
import 'room_drawer.dart';

class RoomEditor extends StatefulWidget {
  const RoomEditor({
    super.key,
    required this.name,
    required this.drawers,
    required this.asset,
    required this.onSave,
  });
  final String name;
  final List<RoomDrawer> drawers;
  final String asset;
  final Future<bool> Function(String, List<RoomDrawer>) onSave;

  @override
  State<RoomEditor> createState() => _RoomEditorState();
}

class _RoomEditorState extends State<RoomEditor> {
  late final drawers = List.of(widget.drawers);
  late String name = widget.name;
  bool saving = false;

  Future<void> editDrawer([int? index]) async {
    final old = index == null ? null : drawers[index];
    final result = await showNameDialog(
      context,
      old == null ? 'Add drawer' : 'Rename drawer',
      'Drawer name',
      old == null ? 'Add' : 'Save',
      initial: old?.name ?? '',
    );
    if (!mounted || result == null) return;
    setState(() {
      if (index == null) {
        drawers.add(
          RoomDrawer(
            result,
            Offset(
              .25 + (drawers.length % 3) * .25,
              .15 + (drawers.length % 4) * .2,
            ),
            [],
          ),
        );
      } else {
        drawers[index] = RoomDrawer(result, old!.position, old.items);
      }
    });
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
              AspectRatio(
                aspectRatio: 396 / 374,
                child: LayoutBuilder(
                  builder: (context, bounds) => Stack(
                    fit: StackFit.expand,
                    children: [
                      SvgPicture.asset(widget.asset),
                      for (var i = 0; i < drawers.length; i++)
                        DrawerPiece(
                          drawer: drawers[i],
                          asset: widget.asset,
                          bounds: bounds.biggest,
                          onTap: () => editDrawer(i),
                          onDrag: (delta) => setState(() {
                            final d = drawers[i];
                            final pos = d.position + delta;
                            drawers[i] = RoomDrawer(
                              d.name,
                              Offset(pos.dx.clamp(0, 1), pos.dy.clamp(0, 1)),
                              d.items,
                            );
                          }),
                        ),
                    ],
                  ),
                ),
              ),
              const Text('Drag a drawer to move it. Tap it to rename.'),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => editDrawer(),
                icon: const Icon(Icons.add),
                label: const Text('Add drawer'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
