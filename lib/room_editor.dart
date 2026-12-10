import 'package:material_ui/material_ui.dart';

import 'furniture.dart';
import 'furniture_catalog.dart';
import 'room_scene.dart';
import 'room_stage.dart';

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
  final catalogKey = GlobalKey();
  RoomDrawer? dragOrigin;
  bool overCatalog = false;

  bool catalogContains(Offset point) {
    final box = catalogKey.currentContext?.findRenderObject() as RenderBox?;
    return box != null &&
        (Offset.zero & box.size).contains(box.globalToLocal(point));
  }

  void finishMove(int index, Offset? point) {
    final origin = dragOrigin;
    final remove = point != null && catalogContains(point);
    setState(() {
      if (origin != null && (remove || point == null)) drawers[index] = origin;
      dragOrigin = null;
      overCatalog = false;
    });
    if (remove) removeDrawer(index, fromCatalog: true);
  }

  final sceneKey = GlobalKey<RoomSceneState>();
  RoomDrawer? preview;
  final previewKind = ValueNotifier<Furniture?>(null);

  void setPreview(RoomDrawer? next) {
    previewKind.value = next?.kind;
    preview = next;
  }

  @override
  void dispose() {
    previewKind.dispose();
    super.dispose();
  }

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
      setPreview(null);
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
        () => drawers[drawers.indexOf(piece)] = piece.copyWith(name: result),
      );
    }
  }

  Widget room() => DragTarget<Furniture>(
    onWillAcceptWithDetails: (_) => !saving,
    onMove: (details) {
      final next = candidate(details);
      if (next?.position != preview?.position || next?.kind != preview?.kind) {
        setState(() => setPreview(next));
      }
    },
    onLeave: (_) {
      if (preview != null) setState(() => setPreview(null));
    },
    onAcceptWithDetails: place,
    builder: (context, _, _) => RoomScene(
      key: sceneKey,
      showZoomControls: true,
      drawers: [...drawers, ?preview],
      dark: widget.dark,
      onDrawer: editDrawer,
      onMovePointer: (i, point) {
        final inside = catalogContains(point);
        if (dragOrigin == null || inside != overCatalog) {
          setState(() {
            dragOrigin ??= drawers[i];
            overCatalog = inside;
          });
        }
      },
      onMoveEnd: finishMove,
      onMove: (i, raw) {
        if (overCatalog) return;
        final d = drawers[i], p = constrainPosition(raw);
        if (p != d.position) {
          setState(() => drawers[i] = d.copyWith(position: p));
        }
      },
    ),
  );

  Future<void> editDrawer(int index) async {
    final d = drawers[index];
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                d.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Rotate left',
                    icon: const Icon(Icons.rotate_left),
                    onPressed: () => Navigator.pop(context, 'left'),
                  ),
                  IconButton(
                    tooltip: 'Rotate right',
                    icon: const Icon(Icons.rotate_right),
                    onPressed: () => Navigator.pop(context, 'right'),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: const Text('Storage'),
              onTap: () => Navigator.pop(context, 'storage'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename furniture'),
              onTap: () => Navigator.pop(context, 'rename'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete furniture'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'left' || action == 'right') {
      setState(
        () => drawers[index] = d.copyWith(
          quarterTurns: d.quarterTurns + (action == 'right' ? 1 : -1),
        ),
      );
      return;
    }
    if (action == 'delete') {
      await removeDrawer(index);
      return;
    }
    if (action == 'storage') {
      await openStorage(index);
      return;
    }
    final result = await showNameDialog(
      context,
      'Rename furniture',
      'Name',
      'Save',
      initial: d.name,
    );
    if (mounted && result != null) {
      setState(() => drawers[index] = d.copyWith(name: result));
    }
  }

  Future<void> removeDrawer(int index, {bool fromCatalog = false}) async {
    final d = drawers[index];
    if (fromCatalog && d.items.isEmpty) {
      setState(() => drawers.removeAt(index));
      return;
    }
    final count = d.items.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${d.name}?'),
        content: Text(
          count == 0
              ? 'This piece is empty.'
              : 'This also deletes the $count stored ${count == 1 ? "item" : "items"} inside.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) setState(() => drawers.removeAt(index));
  }

  Future<void> openStorage(int index) async {
    final d = drawers[index];
    void updateItems(List<String> items) {
      setState(() => drawers[index] = d.copyWith(items: items));
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => BubbleInventory(
        title: d.name,
        items: d.items,
        dark: widget.dark,
        onAddItem: () async {
          final item = await showNameDialog(
            context,
            'Add to ${d.name}',
            'Item name',
            'Add',
          );
          if (mounted && item != null) {
            updateItems([...drawers[index].items, item]);
          }
          return item;
        },
        onUpdateItem: (itemIndex, name) async {
          final items = List.of(drawers[index].items);
          if (name == null) {
            items.removeAt(itemIndex);
          } else {
            items[itemIndex] = name;
          }
          updateItems(items);
          return true;
        },
      ),
    );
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
                        previewKind: previewKind,
                        onClose: () => setState(() => catalogOpen = false),
                      );
                      return Flex(
                        direction: horizontal ? Axis.horizontal : Axis.vertical,
                        children: [
                          Expanded(flex: 3, child: Center(child: room())),
                          if (catalogOpen)
                            Expanded(
                              flex: 2,
                              child: Stack(
                                key: catalogKey,
                                fit: StackFit.expand,
                                children: [
                                  panel,
                                  if (dragOrigin != null)
                                    IgnorePointer(
                                      child: _RemovalTarget(
                                        active: overCatalog,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                if (catalogOpen)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Drag back to the menu to remove. Tap furniture for options.',
                    ),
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

class _RemovalTarget extends StatelessWidget {
  const _RemovalTarget({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = active ? colors.error : colors.primary;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: CustomPaint(
        foregroundPainter: _DashedBorder(accent),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              accent.withValues(alpha: active ? .13 : .04),
              colors.surface.withValues(alpha: active ? .91 : .77),
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.delete_outline_rounded, color: accent, size: 32),
                const SizedBox(height: 6),
                Text(
                  active
                      ? 'Release to remove furniture'
                      : 'Drop here to remove',
                  style: TextStyle(color: colors.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(18),
        ),
      );
    final edge = outline.computeMetrics().first;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (double start = 0; start < edge.length; start += 10) {
      canvas.drawPath(edge.extractPath(start, start + 4), stroke);
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => color != old.color;
}
