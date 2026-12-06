import 'package:material_ui/material_ui.dart';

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
