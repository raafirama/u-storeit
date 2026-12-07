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

  bool catalogOpen = true;
  bool gridLocked = true;
  final sceneKey = GlobalKey<RoomSceneState>();
  RoomDrawer? preview;

  Offset constrainPosition(Offset raw) {
    final p = Offset(raw.dx.clamp(0, 1), raw.dy.clamp(0, 1));
    if (!gridLocked) return p;
    return Offset((p.dx * 8).round() / 8, (p.dy * 8).round() / 8);
  }

  RoomDrawer? candidate(DragTargetDetails<Furniture> details) {
    final p = sceneKey.currentState?.floorPosition(details.offset);
    if (p == null) return null;
    return RoomDrawer(
      details.data.label,
      constrainPosition(p),
      [],
      details.data,
    );
  }

  Future<void> place(DragTargetDetails<Furniture> details) async {
    final piece = candidate(details);
    setState(() {
      preview = null;
      if (piece != null) drawers.add(piece);
    });
    if (piece == null) return;
    // Present the naming prompt after the placed piece has been drawn.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final result = await showNameDialog(
      context,
      'Name ${piece.kind.label.toLowerCase()}',
      'Name',
      'Save',
      initial: piece.name,
    );
    if (mounted && result != null) {
      setState(
        () => drawers[drawers.indexOf(piece)] = RoomDrawer(
          result,
          piece.position,
          piece.items,
          piece.kind,
        ),
      );
    }
  }

  Widget room() => DragTarget<Furniture>(
    onWillAcceptWithDetails: (_) => !saving,
    onMove: (details) {
      final next = candidate(details);
      if (next?.position != preview?.position || next?.kind != preview?.kind) {
        setState(() => preview = next);
      }
    },
    onLeave: (_) {
      if (preview != null) setState(() => preview = null);
    },
    onAcceptWithDetails: place,
    builder: (context, _, _) => RoomScene(
      key: sceneKey,
      showZoomControls: true,
      drawers: [...drawers, ?preview],
      dark: widget.dark,
      onDrawer: editDrawer,
      onMove: (i, raw) {
        final d = drawers[i], p = constrainPosition(raw);
        if (p != d.position) {
          setState(() => drawers[i] = RoomDrawer(d.name, p, d.items, d.kind));
        }
      },
    ),
  );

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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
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
                    const Text('Snap to grid'),
                    Switch(
                      value: gridLocked,
                      onChanged: (v) => setState(() => gridLocked = v),
                    ),
                  ],
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      final horizontal =
                          bounds.maxWidth > bounds.maxHeight * 1.3;
                      final panel = FurnitureCatalog(
                        onClose: () => setState(() => catalogOpen = false),
                      );
                      return Flex(
                        direction: horizontal ? Axis.horizontal : Axis.vertical,
                        children: [
                          Expanded(flex: 3, child: Center(child: room())),
                          if (catalogOpen) Expanded(flex: 2, child: panel),
                        ],
                      );
                    },
                  ),
                ),
                if (catalogOpen)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('Drag furniture onto the floor to place it.'),
                  )
                else
                  TextButton.icon(
                    onPressed: () => setState(() => catalogOpen = true),
                    icon: const Icon(Icons.add),
                    label: const Text('Add furniture'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
