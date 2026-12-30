import 'dart:math' as math;

import 'package:flutter/gestures.dart';

import 'package:material_ui/material_ui.dart';

import 'inventory_item.dart';

import 'room_scene.dart';

import 'item_dialog.dart';
import 'room_drawer.dart';

class RoomStage extends StatefulWidget {
  const RoomStage({
    super.key,
    required this.dark,
    required this.drawers,
    required this.onEdit,
    required this.choosingFurniture,
    required this.onAddItem,
    required this.onUpdateItem,
  });

  final bool dark;
  final List<RoomDrawer> drawers;
  final VoidCallback onEdit;
  final bool choosingFurniture;
  final Future<InventoryItem?> Function(int) onAddItem;
  final Future<bool> Function(int drawerIndex, int index, InventoryItem? name)
  onUpdateItem;

  @override
  State<RoomStage> createState() => RoomStageState();
}

class RoomStageState extends State<RoomStage>
    with SingleTickerProviderStateMixin {
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
    reverseDuration: const Duration(milliseconds: 480),
  );
  final _sceneKey = GlobalKey<RoomSceneState>();
  int? _selected;
  bool _busy = false;
  void reset() {
    // A room switch or camera reset can interrupt a drawer transition.
    if (_opening.isAnimating) _opening.reset();
    _sceneKey.currentState?.reset();
  }

  @override
  void dispose() {
    _opening.dispose();
    super.dispose();
  }

  Future<void> _open(int drawerIndex) async {
    if (_busy) return;
    final drawer = widget.drawers[drawerIndex];
    final update = widget.onUpdateItem;
    final add = widget.onAddItem;
    setState(() {
      _busy = true;
      _selected = drawerIndex;
    });
    try {
      if (!MediaQuery.disableAnimationsOf(context)) {
        await _opening.forward().orCancel;
      }
      if (!mounted ||
          ModalRoute.isCurrentOf(context) == false ||
          widget.choosingFurniture ||
          !identical(widget.drawers.elementAtOrNull(drawerIndex), drawer)) {
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (context) => BubbleInventory(
          onAddItem: () => add(drawerIndex),
          title: drawer.name,
          items: drawer.items,
          dark: widget.dark,
          onUpdateItem: (index, name) => update(drawerIndex, index, name),
        ),
      );
      if (mounted && !MediaQuery.disableAnimationsOf(context)) {
        await _opening.reverse().orCancel;
      }
    } on TickerCanceled {
      return;
    } finally {
      if (mounted) {
        _opening.reset();
        setState(() {
          _busy = false;
          _selected = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _opening,
    builder: (context, _) => IgnorePointer(
      ignoring: _busy,
      child: RoomScene(
        key: _sceneKey,
        drawers: widget.drawers,
        dark: widget.dark,
        onEdit: widget.onEdit,
        highlightFurniture: widget.choosingFurniture,
        onDrawer: widget.choosingFurniture ? widget.onAddItem : _open,
        focusIndex: _selected,
        focus: const Interval(
          0,
          .7,
          curve: Curves.easeInOut,
        ).transform(_opening.value),
        open: const Interval(
          .58,
          1,
          curve: Curves.easeOutBack,
        ).transform(_opening.value),
      ),
    ),
  );
}

class BubbleInventory extends StatefulWidget {
  const BubbleInventory({
    super.key,
    required this.items,
    required this.onAddItem,
    required this.title,
    required this.dark,
    required this.onUpdateItem,
  });

  final Future<InventoryItem?> Function() onAddItem;
  final String title;
  final List<InventoryItem> items;
  final bool dark;
  final Future<bool> Function(int index, InventoryItem? name) onUpdateItem;

  @override
  State<BubbleInventory> createState() => _BubbleInventoryState();
}

enum _ItemAction { edit, delete }

class _BubbleInventoryState extends State<BubbleInventory>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncMotion();
  }

  void syncMotion() {
    if (_managingItem ||
        MediaQuery.disableAnimationsOf(context) ||
        _items.isEmpty) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  late final _items = List.of(widget.items);
  bool _managingItem = false;
  // Positions are local to this inventory session, including duplicate names.
  late final _offsets = List<Offset>.filled(
    widget.items.length,
    Offset.zero,
    growable: true,
  );
  int? _dragged;
  late final _displayOrder = List.generate(
    widget.items.length,
    (i) => i,
    growable: true,
  );

  Future<void> _manageItem(int index) async {
    if (_managingItem) return;
    _managingItem = true;
    syncMotion();
    try {
      final item = _items[index];
      final action = await showDialog<_ItemAction>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(item.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.photo != null) ItemPicture(item, size: 160),
              Text('Stored in ${widget.title}'),
              if (supportsItemPhotos)
                TextButton.icon(
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    item.photo == null ? 'Add photo' : 'Change photo',
                  ),
                  onPressed: () => Navigator.pop(context, _ItemAction.edit),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _ItemAction.edit),
              child: const Text('Edit'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _ItemAction.delete),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (!mounted || action == null) return;

      if (action == _ItemAction.edit) {
        final name = await showItemDialog(
          context,
          'Edit item',
          'Save',
          initial: item,
        );
        if (!mounted || name == null || name == item) return;
        final saved = await widget.onUpdateItem(index, name);
        if (mounted && saved) setState(() => _items[index] = name);
      } else {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete item?'),
            content: Text('Remove “${item.name}” from this drawer?'),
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
        if (!mounted || confirmed != true) return;
        final saved = await widget.onUpdateItem(index, null);
        if (mounted && saved) {
          setState(() {
            _items.removeAt(index);
            _displayOrder.remove(index);
            for (var j = 0; j < _displayOrder.length; j++) {
              if (_displayOrder[j] > index) _displayOrder[j]--;
            }
            _offsets.removeAt(index);
            _dragged = null;
          });
        }
      }
    } finally {
      _managingItem = false;
      if (mounted) syncMotion();
    }
  }

  Widget buildBubbleField(BuildContext context, BoxConstraints bounds) {
    final width = bounds.maxWidth;
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    final sizes = [
      for (final item in _items)
        math.min(
          width,
          (78 + 2.5 * item.name.characters.length).clamp(84.0, 148.0) *
              scale.clamp(1.0, 1.5),
        ),
    ];
    final rows = <List<int>>[];
    double used = 0;
    for (final i in _displayOrder) {
      if (rows.isEmpty || used + sizes[i] - 5 > width - 12) {
        rows.add([]);
        used = 0;
      }
      rows.last.add(i);
      used += sizes[i] - 5;
    }
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, row) => buildBubbleRow(width, rows[row], sizes),
    );
  }

  Widget buildBubbleRow(double width, List<int> indices, List<double> sizes) {
    final height = indices.map((i) => sizes[i]).reduce(math.max) + 48;
    final span =
        indices.fold(0.0, (sum, i) => sum + sizes[i]) -
        5 * (indices.length - 1);
    var x = (width - span) / 2;
    final anchors = <int, double>{};
    for (final i in indices) {
      anchors[i] = x;
      x += sizes[i] - 5;
    }
    final order = [...indices];
    if (order.remove(_dragged)) order.add(_dragged!);
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          for (final i in order)
            AnimatedBuilder(
              key: ValueKey(i),
              animation: _drift,
              builder: (context, child) {
                final phase = 2 * math.pi * _drift.value + i * 2.4;
                final drift =
                    MediaQuery.disableAnimationsOf(context) || _dragged == i
                    ? Offset.zero
                    : Offset(2 * math.sin(phase), 8 * math.cos(phase));
                final base = Offset(anchors[i]!, (height - sizes[i]) / 2);
                // Each neighbor can encroach a few pixels. Their centers stay exposed.
                final minX = _dragged == i || i == indices.first
                    ? -base.dx
                    : -5.0;
                final maxX = _dragged == i || i == indices.last
                    ? width - base.dx - sizes[i]
                    : 5.0;
                Offset constrain(Offset delta) => Offset(
                  delta.dx.clamp(minX, math.max(minX, maxX)).toDouble(),
                  delta.dy.clamp(-base.dy, base.dy).toDouble(),
                );
                final shift = constrain(_offsets[i] + drift);
                return Positioned(
                  left: base.dx + shift.dx,
                  top: base.dy + shift.dy,
                  child: GestureDetector(
                    dragStartBehavior: DragStartBehavior.down,
                    onPanStart: (_) => setState(() {
                      _offsets[i] = shift;
                      _dragged = i;
                    }),
                    onPanUpdate: (event) => setState(() {
                      final next = _offsets[i] + event.delta;
                      _offsets[i] = Offset(
                        next.dx.clamp(-base.dx, width - base.dx - sizes[i]),
                        next.dy.clamp(-base.dy, base.dy),
                      );
                    }),
                    onPanEnd: (_) => setState(() {
                      final center = base.dx + _offsets[i].dx + sizes[i] / 2;
                      var target = i;
                      var nearest = double.infinity;
                      for (final other in indices) {
                        final midpoint = anchors[other]! + sizes[other] / 2;
                        final distance = (center - midpoint).abs();
                        if (distance < nearest) {
                          nearest = distance;
                          target = other;
                        }
                      }
                      if (target != i) {
                        final slot = _displayOrder.indexOf(target);
                        _displayOrder.remove(i);
                        _displayOrder.insert(slot, i);
                        _offsets[i] = Offset(0, _offsets[i].dy);
                      }
                      _dragged = null;
                    }),
                    onPanCancel: () => setState(() => _dragged = null),
                    child: child,
                  ),
                );
              },
              child: _ItemBubble(
                item: _items[i],
                index: i,
                size: sizes[i],
                dark: widget.dark,
                onTap: () => _manageItem(i),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FractionallySizedBox(
      heightFactor: .63,
      child: Column(
        children: [
          Text(
            '${widget.title} inventory',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          TextButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add item'),
            onPressed: () async {
              if (_managingItem) return;
              _managingItem = true;
              syncMotion();
              try {
                final added = await widget.onAddItem();
                if (mounted && added != null) {
                  setState(() {
                    _displayOrder.add(_items.length);
                    _items.add(added);
                    _offsets.add(Offset.zero);
                  });
                }
              } finally {
                _managingItem = false;
                if (mounted) syncMotion();
              }
            },
          ),
          Expanded(
            child: _items.isEmpty
                ? const Center(child: Text('No items here yet.'))
                : LayoutBuilder(builder: buildBubbleField),
          ),
        ],
      ),
    ),
  );
}

class _ItemBubble extends StatelessWidget {
  const _ItemBubble({
    required this.item,
    required this.index,
    required this.size,
    required this.dark,
    required this.onTap,
  });

  final InventoryItem item;
  final int index;
  final double size;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Duration(milliseconds: 240 + (index % 8) * 34),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Transform.translate(
        offset: Offset(0, -18 * (1 - value)),
        child: Opacity(opacity: value, child: child),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: dark ? const Color(0xffa1bc7d) : Colors.white,
          ),
          gradient: RadialGradient(
            center: const Alignment(-.35, -.45),
            colors: dark
                ? const [Color(0xff586444), Color(0xff303d31)]
                : const [Colors.white, Color(0xffd6def4)],
          ),
        ),
        child: SizedBox.square(
          dimension: size,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(
                horizontal: size * .13,
                vertical: size * .12,
              ),
              foregroundColor: dark
                  ? const Color(0xfff0f6e5)
                  : const Color(0xff303b53),
              shape: const CircleBorder(),
            ),
            onPressed: onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(child: ItemPicture(item, size: size * .32)),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: size * .70,
                      child: Text(
                        item.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, height: 1.12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
