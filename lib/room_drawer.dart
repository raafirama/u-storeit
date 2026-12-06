import 'package:material_ui/material_ui.dart';

import 'furniture.dart';

class RoomDrawer {
  const RoomDrawer(
    this.name,
    this.position,
    this.items, [
    this.kind = Furniture.drawer,
  ]);
  final Furniture kind;

  final String name;
  // Fraction of available travel, so the whole drawer stays on screen.
  final Offset position;
  final List<String> items;

  factory RoomDrawer.fromJson(Map<String, dynamic> json) => RoomDrawer(
    json['name'] as String,
    Offset((json['x'] as num).toDouble(), (json['y'] as num).toDouble()),
    List<String>.from(json['items'] as List),
    Furniture.values.firstWhere(
      (f) => f.name == json['kind'],
      orElse: () => Furniture.drawer,
    ),
  );

  Map<String, Object> toJson() => {
    'kind': kind.name,
    'name': name,
    'x': position.dx,
    'y': position.dy,
    'items': items,
  };
}
