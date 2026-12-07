import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'room_scene.dart';
import 'item_emoji.dart';

import 'name_dialog.dart';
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
  final Future<String?> Function(int) onAddItem;
  final Future<bool> Function(int drawerIndex, int index, String? name)
  onUpdateItem;

  @override
  State<RoomStage> createState() => RoomStageState();
}

class RoomStageState extends State<RoomStage>
    with SingleTickerProviderStateMixin {
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  final _sceneKey = GlobalKey<RoomSceneState>();
  int? _selected;
  bool _busy = false;
  void reset() => _sceneKey.currentState?.reset();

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
      if (!mounted) return;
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

  final Future<String?> Function() onAddItem;
  final String title;
  final List<String> items;
  final bool dark;
  final Future<bool> Function(int index, String? name) onUpdateItem;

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
    if (MediaQuery.disableAnimationsOf(context) || _items.isEmpty) {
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

  Future<void> _manageItem(int index) async {
    if (_managingItem) return;
    _managingItem = true;
    try {
      final item = _items[index];
      final action = await showDialog<_ItemAction>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(item),
          content: Text('Stored in ${widget.title}'),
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
        final name = await showNameDialog(
          context,
          'Edit item',
          'Item name',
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
            content: Text('Remove “$item” from this drawer?'),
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
          setState(() => _items.removeAt(index));
          syncMotion();
        }
      }
    } finally {
      _managingItem = false;
    }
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
              try {
                final added = await widget.onAddItem();
                if (mounted && added != null) {
                  setState(() => _items.add(added));
                  syncMotion();
                }
              } finally {
                _managingItem = false;
              }
            },
          ),
          Expanded(
            child: _items.isEmpty
                ? const Center(child: Text('No items here yet.'))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 144,
                          mainAxisExtent: 124,
                        ),
                    itemCount: _items.length,
                    itemBuilder: (context, index) => AnimatedBuilder(
                      animation: _drift,
                      builder: (context, child) {
                        final phase = _drift.value * 2 * math.pi;
                        final seed = index * 2.4;
                        final drift = MediaQuery.disableAnimationsOf(context)
                            ? Offset.zero
                            : Offset(
                                10 * math.sin(phase + seed) +
                                    3 * math.sin(2 * phase + seed),
                                14 * math.cos(phase * (1 + index % 2) + seed),
                              );
                        return Transform.translate(offset: drift, child: child);
                      },
                      child: Center(
                        child: _ItemBubble(
                          item: _items[index],
                          index: index,
                          dark: widget.dark,
                          onTap: () => _manageItem(index),
                        ),
                      ),
                    ),
                  ),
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
    required this.dark,
    required this.onTap,
  });

  final String item;
  final int index;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = 72.0 + (index % 3) * 8;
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
              padding: const EdgeInsets.all(8),
              foregroundColor: dark
                  ? const Color(0xfff0f6e5)
                  : const Color(0xff303b53),
              shape: const CircleBorder(),
            ),
            onPressed: onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Text(
                    itemEmoji(item),
                    style: const TextStyle(fontSize: 19),
                  ),
                ),
                Flexible(
                  child: Text(
                    item,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
