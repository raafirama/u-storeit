import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:u_storeit/room_scene.dart';
import 'package:u_storeit/room_drawer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:u_storeit/main.dart';

void main() {
  void reducedMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(412, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
  }

  test(
    'legacy furniture faces forward and quarter turns wrap in both directions',
    () {
      final piece = RoomDrawer.fromJson({
        'name': 'Bed',
        'kind': 'bed',
        'x': .5,
        'y': .5,
        'items': ['Shirt'],
      });
      expect(piece.quarterTurns, 0);
      final left = piece.copyWith(quarterTurns: -1);
      expect(left.rotateLocal(0, 1), const Offset(1, 0));
      final right = left.copyWith(quarterTurns: left.quarterTurns + 2);
      expect(right.rotateLocal(0, 1), const Offset(-1, 0));
      expect(
        right.copyWith(quarterTurns: 4).rotateLocal(0, 1),
        const Offset(0, 1),
      );
    },
  );

  testWidgets('rotating furniture survives saving and reopening the app', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drawer · 8').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Rotate right'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.resetStatic();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    final drawer = tester
        .widget<RoomScene>(find.byType(RoomScene).hitTestable())
        .drawers
        .first;
    expect(drawer.quarterTurns, 1);
    expect(drawer.items, hasLength(8));
  });

  testWidgets('confirms deleting furniture and persists an empty room', (
    tester,
  ) async {
    await start(tester);
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).hitTestable());
      await tester.pumpAndSettle();
    }

    await tap('Edit');
    await tap('Drawer · 8');
    await tap('Delete furniture');
    expect(find.textContaining('8 stored items'), findsOneWidget);
    await tap('Cancel');
    await tap('Drawer · 8');
    await tap('Delete furniture');
    await tap('Delete');
    expect(find.text('Drawer · 8').hitTestable(), findsNothing);
    await tap('Done');
    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.resetStatic();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Bedroom · 0 items'), findsOneWidget);
    await tap('Add item');
    expect(find.text('Add furniture in Edit room first.'), findsOneWidget);
  });
  testWidgets('adds from storage and confirms a drop into the catalog', (
    tester,
  ) async {
    reducedMotion(tester);
    await start(tester);
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).hitTestable());
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tap('Dark');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap('Edit');
    await tap('Drawer · 8');
    await tap('Storage');
    await tap('Add item');
    await tester.enterText(find.byType(TextFormField), 'Ring');
    await tap('Add');
    expect(find.text('Ring'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final drawer = find.text('Drawer · 9').hitTestable();
    final origin = tester.getCenter(drawer);
    final drag = await tester.startGesture(origin - const Offset(0, 20));
    await drag.moveBy(const Offset(16, 22));
    await tester.pump();
    await drag.moveTo(tester.getCenter(find.text('Shelf')));
    await tester.pump();
    expect(find.text('Release to remove furniture'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.textContaining('9 stored items'), findsOneWidget);
    await tap('Cancel');
    expect(tester.getCenter(drawer), origin);
    await tap('Done');
    await tap('Drawer · 9');
    await tap('Add item');
    await tester.enterText(find.byType(TextFormField), 'Coins');
    await tap('Add');
    expect(find.text('Coins'), findsOneWidget);
  });

  testWidgets('returning empty furniture removes it without a prompt', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'tuckspace.inventory.v1': '{"Home":[{"name":"Bedroom","items":[]}]}',
    });
    await tester.binding.setSurfaceSize(const Size(412, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(
      tester.getCenter(find.text('Drawer · 0').hitTestable()),
    );
    await drag.moveBy(const Offset(0, 30));
    await tester.pump();
    await drag.moveTo(tester.getCenter(find.text('Shelf')));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<RoomScene>(find.byType(RoomScene).hitTestable()).drawers,
      isEmpty,
    );
  });
  testWidgets('a long-name bubble fits and can be dragged past its neighbor', (
    tester,
  ) async {
    reducedMotion(tester);
    SharedPreferences.setMockInitialValues({
      'tuckspace.inventory.v1':
          '{"Home":[{"name":"Bedroom","items":["fortnite shirt","Keys"]}]}',
    });
    await tester.binding.setSurfaceSize(const Size(412, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drawer · 2'));
    await tester.pumpAndSettle();
    final shirt = find.text('fortnite shirt');
    final keys = find.text('Keys');
    Finder button(Finder label) =>
        find.ancestor(of: label, matching: find.byType(TextButton)).first;
    final shirtRect = tester.getRect(button(shirt));
    final keysRect = tester.getRect(button(keys));
    expect(shirtRect.width, greaterThan(keysRect.width));
    expect(shirtRect.right - keysRect.left, inInclusiveRange(1, 15));
    expect(shirtRect.contains(tester.getRect(shirt).bottomRight), isTrue);
    final drag = await tester.startGesture(shirtRect.center);
    await drag.moveBy(const Offset(22, 0));
    await tester.pump();
    for (var step = 0; step < 8; step++) {
      await drag.moveBy(
        Offset((keysRect.center.dx - shirtRect.center.dx) / 8, 0),
      );
      await tester.pump();
    }
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(shirt).dx, greaterThan(tester.getCenter(keys).dx));
    await tester.tap(shirt);
    await tester.pumpAndSettle();
    expect(find.text('Stored in Drawer'), findsOneWidget);
  });

  testWidgets('a full orbit paints a floor and two visible walls', (
    tester,
  ) async {
    final key = GlobalKey<RoomSceneState>();
    for (var step = 0; step <= 16; step++) {
      key.currentState?.yaw = step * math.pi / 8;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 360,
              child: RoomScene(
                key: key,
                drawers: const [],
                dark: false,
                onDrawer: (_) {},
              ),
            ),
          ),
        ),
      );
      final scene = find.byType(RoomScene);
      final surface = find
          .descendant(of: scene, matching: find.byType(CustomPaint))
          .first;
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(surface)
          .painter!
          .paint(canvas, tester.getSize(surface));
      final faces = [
        for (final call in canvas.invocations)
          if (call.invocation.memberName == #drawPath &&
              (call.invocation.positionalArguments[1] as Paint).style ==
                  PaintingStyle.fill)
            call.invocation.positionalArguments.first as Path,
      ];
      expect(faces, hasLength(3), reason: 'orbit step $step');
      for (final face in faces) {
        expect(
          face.contains(face.getBounds().center),
          isTrue,
          reason: 'orbit step $step',
        );
      }
    }
  });

  testWidgets(
    'vertical and diagonal orbits take priority inside a scrollable Home',
    (tester) async {
      await start(tester);
      await tester.binding.setSurfaceSize(const Size(412, 620));
      await tester.pumpAndSettle();
      final scene = find.byType(RoomScene);
      final camera = tester.state<RoomSceneState>(scene);
      final center = tester.getCenter(scene);
      final startPitch = camera.pitch;
      final startYaw = camera.yaw;
      await tester.dragFrom(center, const Offset(0, -75));
      await tester.pumpAndSettle();
      expect(camera.pitch, lessThan(startPitch));
      await tester.dragFrom(center, const Offset(75, 55));
      await tester.pumpAndSettle();
      expect(camera.yaw, greaterThan(startYaw));
      expect(tester.getCenter(scene), center);

      await tester.drag(find.text('Your space'), const Offset(0, -80));
      await tester.pumpAndSettle();
      expect(tester.getCenter(scene).dy, lessThan(center.dy));
      await tester.tap(find.text('Drawer · 8'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Drawer inventory'), findsOneWidget);
    },
  );

  testWidgets('resetting the camera during a drawer zoom restores room input', (
    tester,
  ) async {
    await start(tester);
    final scene = find.byType(RoomScene);
    final camera = tester.state<RoomSceneState>(scene);
    await tester.tap(find.text('Drawer · 8'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 230));
    expect(tester.widget<RoomScene>(scene).focus, greaterThan(0));
    await tester.tap(find.byTooltip('Reset camera'));
    await tester.pumpAndSettle();
    expect(tester.widget<RoomScene>(scene).focus, 0);
    final startYaw = camera.yaw;
    await tester.drag(scene, const Offset(-80, 0));
    await tester.pumpAndSettle();
    expect(camera.yaw, lessThan(startYaw));
  });

  testWidgets('Home keeps wheel and pinch zoom without visible controls', (
    tester,
  ) async {
    await start(tester);
    final state = tester.state<RoomSceneState>(find.byType(RoomScene));
    expect(find.byTooltip('Zoom in'), findsNothing);
    expect(find.byTooltip('Zoom out'), findsNothing);
    expect(find.text('100%'), findsNothing);
    final center = tester.getCenter(find.byType(RoomScene));
    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: const Offset(0, -80)),
    );
    await tester.pump();
    expect(state.zoom, greaterThan(1));
    final beforePinch = state.zoom;
    const pointer = 9;
    await tester.sendEventToBinding(
      PointerPanZoomStartEvent(pointer: pointer, position: center),
    );
    for (final scale in [1.1, 1.25, 1.4]) {
      await tester.sendEventToBinding(
        PointerPanZoomUpdateEvent(
          pointer: pointer,
          position: center,
          scale: scale,
        ),
      );
      await tester.pump();
    }
    await tester.sendEventToBinding(
      PointerPanZoomEndEvent(pointer: pointer, position: center),
    );
    expect(state.zoom, greaterThan(beforePinch));
  });

  testWidgets(
    'pinching over furniture zooms the editor without moving the piece',
    (tester) async {
      await start(tester);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      final scene = find.byType(RoomScene).hitTestable();
      final state = tester.state<RoomSceneState>(scene);
      final before = tester.widget<RoomScene>(scene).drawers.first.position;
      final center = tester.getCenter(find.text('Drawer · 8').hitTestable());
      final left = await tester.startGesture(center - const Offset(8, 0));
      final right = await tester.startGesture(center + const Offset(8, 0));
      for (var i = 0; i < 5; i++) {
        await left.moveBy(const Offset(-5, 0));
        await right.moveBy(const Offset(5, 0));
        await tester.pump();
      }
      await left.up();
      await right.up();
      expect(state.zoom, greaterThan(1.2));
      expect(tester.widget<RoomScene>(scene).drawers.first.position, before);
    },
  );

  testWidgets('search reaches matching rooms across profiles from Home', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Find something...'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ADAPTER');
    await tester.pumpAndSettle();
    expect(find.text('Work · Office'), findsOneWidget);
    expect(find.text('Adapter'), findsOneWidget);
    expect(find.text('Home · Bedroom'), findsNothing);
  });
  testWidgets(
    'orbit changes the drawer projection and bubbles drift while tappable',
    (tester) async {
      await start(tester);
      final drawer = find.text('Drawer · 8');
      final initial = tester.getCenter(drawer);
      final scene = find.byType(RoomScene);
      await tester.dragFrom(
        tester.getCenter(scene) - const Offset(0, 70),
        const Offset(72, 0),
      );
      await tester.pumpAndSettle();
      expect((tester.getCenter(drawer) - initial).distance, greaterThan(5));
      await tester.tap(drawer);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 850));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final watch = find.text('Watch');
      final first = tester.getCenter(watch);
      await tester.pump(const Duration(seconds: 2));
      expect((tester.getCenter(watch) - first).distance, greaterThan(3));
      await tester.tap(watch);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Stored in Drawer'), findsOneWidget);
      final paused = tester.getCenter(watch.first);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getCenter(watch.first), paused);
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getCenter(watch), isNot(paused));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(tester.widget<RoomScene>(scene).focus, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(tester.widget<RoomScene>(scene).focus, 0);
    },
  );

  testWidgets(
    'migrates an old room and restores a second drawer and its position',
    (tester) async {
      reducedMotion(tester);
      SharedPreferences.setMockInitialValues({
        'tuckspace.inventory.v1':
            '{"Home":[{"name":"Bedroom","items":["Old keys"]}]}',
      });
      await tester.binding.setSurfaceSize(const Size(412, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      Future<void> tapText(String text) async {
        await tester.tap(find.text(text).hitTestable());
        await tester.pumpAndSettle();
      }

      await tapText('Edit');
      expect(find.byType(FurnitureThumbnail), findsNWidgets(6));
      final editorScene = find.byType(RoomScene).hitTestable();
      final originalX = tester
          .getCenter(find.text('Drawer · 1').hitTestable())
          .dx;
      await tester.tap(find.byTooltip('Zoom in').hitTestable());
      await tester.pump();
      expect(find.text('120%').hitTestable(), findsOneWidget);
      expect(
        tester.getCenter(find.text('Drawer · 1').hitTestable()).dx,
        lessThan(originalX),
      );
      await tester.tap(find.byTooltip('Zoom out').hitTestable());
      await tester.pump();
      expect(editorScene, findsOneWidget);
      await tester.enterText(find.byType(TextField), 'shel');
      await tester.pumpAndSettle();
      expect(find.text('Desk'), findsNothing);
      final scene = find.byType(RoomScene).hitTestable();
      final floor = tester.getCenter(scene) + const Offset(10, 40);
      final shelf = find.text('Shelf');
      final tileDrag = await tester.startGesture(tester.getCenter(shelf));
      await tileDrag.moveBy(const Offset(0, -22));
      await tileDrag.moveTo(floor);
      await tester.pump();
      expect(find.text('Shelf · 0'), findsOneWidget);
      expect(find.byType(FurnitureThumbnail), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      await tileDrag.up();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Bedside');
      await tapText('Save');
      final piece = find.text('Bedside · 0').hitTestable();
      final before = tester.getCenter(piece);
      final move = await tester.startGesture(before);
      for (var k = 0; k < 10; k++) {
        await move.moveBy(const Offset(5, -2));
        await tester.pump();
      }
      final placed = tester.widget<RoomScene>(scene).drawers.last.position;
      expect(placed.dx * 8, (placed.dx * 8).roundToDouble());
      expect(placed.dy * 8, (placed.dy * 8).roundToDouble());
      final moved = tester.getCenter(piece);
      expect(moved.dx, greaterThan(before.dx));
      await move.up();
      await tester.pumpAndSettle();
      await tapText('Done');
      await tapText('Add item');
      await tapText('Bedside · 0');
      await tester.enterText(find.byType(TextFormField), 'Charger');
      await tapText('Add');
      await tester.pumpWidget(const SizedBox.shrink());
      SharedPreferences.resetStatic();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tapText('Edit');
      expect(tester.getCenter(find.text('Bedside · 1').hitTestable()), moved);
      await tapText('Done');
      await tapText('Bedside · 1');
      expect(find.text('Charger'), findsOneWidget);
      expect(find.text('🔌'), findsOneWidget);
      expect(find.text('Old keys'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapText('Drawer · 1');
      expect(find.text('Old keys'), findsOneWidget);
      expect(find.text('Charger'), findsNothing);
    },
  );

  testWidgets(
    'switches profiles, selects a room, renames it and changes theme',
    (tester) async {
      reducedMotion(tester);
      await start(tester);
      expect(find.text('Your space'), findsOneWidget);
      expect(find.text('Bedroom · 8 items'), findsOneWidget);

      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();
      expect(find.text('Office · 2 items'), findsOneWidget);

      await tester.tap(find.byTooltip('Choose room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supply room'));
      await tester.pumpAndSettle();
      expect(find.text('Supply room · 1 item'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close catalog'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Rename room'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Workshop');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Workshop'), findsOneWidget);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Your space'))).brightness,
        Brightness.dark,
      );
    },
  );

  testWidgets(
    'restores an added item in its profile and room after restarting',
    (tester) async {
      reducedMotion(tester);
      await start(tester);
      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Choose room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supply room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<RoomScene>(find.byType(RoomScene)).highlightFurniture,
        isTrue,
      );
      await tester.tap(find.text('Drawer · 1'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Spare battery');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      SharedPreferences.resetStatic();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Bedroom · 8 items'), findsOneWidget);
      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();
      expect(find.text('Office · 2 items'), findsOneWidget);
      await tester.tap(find.byTooltip('Choose room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supply room'));
      await tester.pumpAndSettle();
      expect(find.text('Supply room · 2 items'), findsOneWidget);
      await tester.tap(find.text('Drawer · 2'));
      await tester.pumpAndSettle();
      expect(find.text('Drawer inventory'), findsOneWidget);
      expect(find.text('Spare battery'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Find something...'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'BATTERY');
      await tester.pumpAndSettle();
      expect(find.text('Spare battery'), findsOneWidget);
      expect(find.text('Work · Supply room'), findsOneWidget);
      expect(find.text('Stapler'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drawer · 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spare battery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit').hitTestable());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Camera battery');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Camera battery'), findsOneWidget);
      expect(find.text('Spare battery'), findsNothing);

      await tester.tap(find.text('Stapler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Stapler'), findsOneWidget);
      await tester.tap(find.text('Stapler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Stapler'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      SharedPreferences.resetStatic();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Choose room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supply room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drawer · 1'));
      await tester.pumpAndSettle();
      expect(find.text('Camera battery'), findsOneWidget);
      expect(find.text('Spare battery'), findsNothing);
      expect(find.text('Stapler'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Find something...'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Camera battery');
      await tester.pumpAndSettle();
      expect(find.text('Work · Supply room'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Stapler');
      await tester.pumpAndSettle();
      expect(find.text('No items found'), findsOneWidget);
    },
  );
}
