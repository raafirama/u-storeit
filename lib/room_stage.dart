import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

class RoomStage extends StatefulWidget {
  const RoomStage({
    super.key,
    required this.asset,
    required this.dark,
    required this.items,
    required this.onEdit,
  });

  final String asset;
  final bool dark;
  final List<String> items;
  final VoidCallback onEdit;

  @override
  State<RoomStage> createState() => RoomStageState();
}

class RoomStageState extends State<RoomStage>
    with SingleTickerProviderStateMixin {
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  double _angle = 0;
  double _zoom = 1;
  double _startZoom = 1;
  bool _busy = false;

  void reset() => setState(() {
    _angle = 0;
    _zoom = 1;
  });

  @override
  void dispose() {
    _opening.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_busy) return;
    setState(() => _busy = true);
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
        builder: (context) =>
            _BubbleInventory(items: widget.items, dark: widget.dark),
      );
    } on TickerCanceled {
      return;
    } finally {
      if (mounted) {
        _opening.reset();
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 396 / 374,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final height = bounds.maxHeight;
        final glass = widget.dark
            ? const Color(0xffddebcb)
            : const Color(0xdfffffff);
        return ClipRect(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: _busy ? null : (_) => _startZoom = _zoom,
            onScaleUpdate: _busy
                ? null
                : (details) {
                    setState(() {
                      if (details.pointerCount > 1) {
                        _zoom = (_startZoom * details.scale).clamp(0.8, 1.45);
                      } else {
                        _angle = (_angle + details.focalPointDelta.dx / 240)
                            .clamp(-0.45, 0.45);
                      }
                    });
                  },
            child: AnimatedBuilder(
              animation: _opening,
              builder: (context, child) {
                final focus = const Interval(
                  0,
                  0.64,
                  curve: Curves.easeInOut,
                ).transform(_opening.value);
                final open = const Interval(
                  0.55,
                  1,
                  curve: Curves.easeOutBack,
                ).transform(_opening.value);
                final tilt = Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(_angle * (1 - focus));
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Transform.translate(
                      offset: Offset(
                        width * .16 * focus,
                        -height * .07 * focus,
                      ),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: tilt,
                        child: Transform.scale(
                          scale: lerpDouble(_zoom, 1.55, focus)!,
                          child: Opacity(
                            opacity: 1 - focus,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                SvgPicture.asset(
                                  widget.asset,
                                  excludeFromSemantics: true,
                                ),
                                Positioned(
                                  left: width * .09,
                                  top: height * .39,
                                  width: width * .27,
                                  height: height * .31,
                                  child: Semantics(
                                    label: 'Open drawer',
                                    button: true,
                                    onTap: _busy ? null : _open,
                                    child: GestureDetector(
                                      excludeFromSemantics: true,
                                      behavior: HitTestBehavior.opaque,
                                      onTap: _busy ? null : _open,
                                      onLongPress: _busy ? null : widget.onEdit,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: width * .05,
                                  top: height * .15,
                                  child: GestureDetector(
                                    onLongPress: _busy ? null : widget.onEdit,
                                    child: TextButton(
                                      onPressed: _busy ? null : _open,
                                      style: TextButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xff35434b,
                                        ),
                                        backgroundColor: glass,
                                        minimumSize: const Size(106, 36),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                      ),
                                      child: Text(
                                        'Drawer · ${widget.items.length}',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (focus > 0)
                      IgnorePointer(
                        child: Opacity(
                          opacity: focus,
                          child: Center(
                            child: Transform.scale(
                              scale: lerpDouble(.68, 1, focus)!,
                              child: _FrontDrawer(open: open, glass: glass),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    ),
  );
}

class _FrontDrawer extends StatelessWidget {
  const _FrontDrawer({required this.open, required this.glass});

  final double open;
  final Color glass;

  @override
  Widget build(BuildContext context) {
    final rim = Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: 154,
      height: 160,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: rim.withValues(alpha: .75)),
              color: glass.withValues(alpha: .43),
            ),
          ),
          for (var index = 2; index >= 0; index--)
            Positioned(
              left: 10,
              right: 10,
              top: 12 + index * 46 + (index == 0 ? open * 17 : 0),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: glass,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: rim.withValues(alpha: .55)),
                  boxShadow: index == 0 && open > 0
                      ? [
                          BoxShadow(
                            color: rim.withValues(alpha: .3),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 25,
                  height: 3,
                  decoration: BoxDecoration(
                    color: rim,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          if (open > .4)
            Positioned(
              top: 0,
              right: 0,
              child: Icon(
                Icons.auto_awesome,
                color: rim.withValues(alpha: open.clamp(0.0, 1.0)),
                size: 24,
              ),
            ),
        ],
      ),
    );
  }
}

class _BubbleInventory extends StatelessWidget {
  const _BubbleInventory({required this.items, required this.dark});

  final List<String> items;
  final bool dark;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FractionallySizedBox(
      heightFactor: .63,
      child: Column(
        children: [
          Text(
            'Drawer inventory',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('This drawer is empty.'))
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 12,
                      children: [
                        for (final (index, item) in items.indexed)
                          _ItemBubble(item: item, index: index, dark: dark),
                      ],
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
  });

  final String item;
  final int index;
  final bool dark;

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
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(item),
                content: const Text('Stored in this drawer'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            child: Text(
              item,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}
