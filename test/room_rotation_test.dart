import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:u_storeit/main.dart';
import 'package:u_storeit/room_scene.dart';

void main() {
  testWidgets(
    'repeated orbits and cancellations keep Settings and storage tappable',
    (tester) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(1080, 2448);
      tester.view.padding = const FakeViewPadding(top: 135, bottom: 64);
      addTearDown(tester.view.reset);
      final furniture = [
        ('Drawer', 'drawer', .125, .125, 8),
        ('Freezer', 'shelf', .5, .125, 6),
        ('Wardrobe', 'cabinet', 1.0, .25, 0),
        ('Bed', 'bed', .125, .625, 0),
        ('Drawer', 'drawer', .5, 1.0, 0),
        ('Desk', 'desk', .875, .75, 0),
      ];
      final room = {
        'name': 'Bedroom',
        'drawers': [
          for (final (name, kind, x, y, n) in furniture)
            {
              'name': name,
              'kind': kind,
              'x': x,
              'y': y,
              'items': List.generate(n, (i) => 'Item $i'),
            },
        ],
      };
      SharedPreferences.setMockInitialValues({
        'tuckspace.inventory.v1': jsonEncode({
          'Home': [
            room,
            {'name': 'Living room', 'items': []},
            {'name': 'Storage', 'items': []},
          ],
          'Work': [
            {'name': 'Office', 'items': []},
          ],
          'Garage': [
            {'name': 'My room', 'items': []},
          ],
        }),
      });
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final roomFinder = find.byType(RoomScene);
      expect(find.text('Bedroom · 14 items'), findsOneWidget);
      final drawer = find.text('Drawer · 8');
      for (var pass = 0; pass < 6; pass++) {
        final label = tester.widget<Text>(drawer);
        final before = tester.getCenter(drawer);
        final direction = pass.isEven ? 1.0 : -1.0;
        final center = tester.getCenter(roomFinder);
        final pointer = await tester.startGesture(
          center - Offset(120 * direction, 0),
        );
        for (var step = 0; step < 24; step++) {
          await pointer.moveBy(Offset(10 * direction, 8 * math.sin(step / 3)));
          await tester.pump(const Duration(milliseconds: 16));
        }
        // The label must move live without rebuilding it for every pointer move.
        expect(tester.widget<Text>(drawer), same(label));
        expect((tester.getCenter(drawer) - before).distance, greaterThan(5));
        if (pass.isEven) {
          await pointer.cancel();
        } else {
          await pointer.up();
        }
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Appearance'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      await tester.tap(drawer.hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Drawer inventory'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    },
  );
}
