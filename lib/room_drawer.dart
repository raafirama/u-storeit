import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

class RoomDrawer {
  const RoomDrawer(this.name, this.position, this.items);

  final String name;
  // Fraction of available travel, so the whole drawer stays on screen.
  final Offset position;
  final List<String> items;

  factory RoomDrawer.fromJson(Map<String, dynamic> json) => RoomDrawer(
    json['name'] as String,
    Offset((json['x'] as num).toDouble(), (json['y'] as num).toDouble()),
    List<String>.from(json['items'] as List),
  );

  Map<String, Object> toJson() => {
    'name': name,
    'x': position.dx,
    'y': position.dy,
    'items': items,
  };
}

class DrawerPiece extends StatelessWidget {
  const DrawerPiece({
    super.key,
    required this.drawer,
    required this.asset,
    required this.bounds,
    required this.onTap,
    this.onDrag,
  });
  final RoomDrawer drawer;
  final String asset;
  final Size bounds;
  final VoidCallback? onTap;
  final ValueChanged<Offset>? onDrag;

  @override
  Widget build(BuildContext context) {
    final width = bounds.width * .31;
    final height = bounds.height * .38;
    final dx = bounds.width - width;
    final dy = bounds.height - height;
    return Positioned(
      left: dx * drawer.position.dx,
      top: dy * drawer.position.dy,
      width: width,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onPanUpdate: onDrag == null
            ? null
            : (event) =>
                  onDrag!(Offset(event.delta.dx / dx, event.delta.dy / dy)),
        child: Column(
          children: [
            Expanded(
              child: SvgPicture.asset(
                asset.replaceFirst('.svg', '-drawer.svg'),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '${drawer.name} · ${drawer.items.length}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
