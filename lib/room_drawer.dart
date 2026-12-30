import 'package:material_ui/material_ui.dart';

import 'inventory_item.dart';

import 'furniture.dart';

class RoomDrawer {
  const RoomDrawer(
    this.name,
    this.position,
    this.items, [
    this.kind = Furniture.drawer,
    this.quarterTurns = 0,
  ]);
  final Furniture kind;

  final int quarterTurns;

  RoomDrawer copyWith({
    String? name,
    Offset? position,
    List<InventoryItem>? items,
    int? quarterTurns,
  }) => RoomDrawer(
    name ?? this.name,
    position ?? this.position,
    items ?? this.items,
    kind,
    (quarterTurns ?? this.quarterTurns) % 4,
  );

  Offset rotateLocal(double x, double z) => switch (quarterTurns) {
    1 => Offset(-z, x),
    2 => Offset(-x, -z),
    3 => Offset(z, -x),
    _ => Offset(x, z),
  };

  final String name;
  // Fraction of available travel, so the whole drawer stays on screen.
  final Offset position;
  final List<InventoryItem> items;

  factory RoomDrawer.fromJson(Map<String, dynamic> json) => RoomDrawer(
    json['name'] as String,
    Offset((json['x'] as num).toDouble(), (json['y'] as num).toDouble()),
    (json['items'] as List).map(InventoryItem.fromJson).toList(),
    Furniture.values.firstWhere(
      (f) => f.name == json['kind'],
      orElse: () => Furniture.drawer,
    ),
    (json['quarterTurns'] as int? ?? 0) % 4,
  );

  Map<String, Object> toJson() => {
    'kind': kind.name,
    'quarterTurns': quarterTurns,
    'name': name,
    'x': position.dx,
    'y': position.dy,
    'items': items,
  };
}
