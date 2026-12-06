import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:u_storeit/main.dart';

void main() {
  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(412, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'migrates an old room and restores a second drawer and its position',
    (tester) async {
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
      await tapText('Add drawer');
      await tester.enterText(find.byType(TextFormField), 'Bedside');
      await tapText('Add');
      final piece = find.text('Bedside · 0').hitTestable();
      final before = tester.getCenter(piece);
      await tester.drag(piece, const Offset(55, -35));
      await tester.pumpAndSettle();
      final moved = tester.getCenter(piece);
      expect(moved.dx, greaterThan(before.dx));
      expect(moved.dy, lessThan(before.dy));
      await tapText('Done');
      await tapText('Add item');
      await tapText('Bedside');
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
      await start(tester);
      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Choose room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supply room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add item'));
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
      expect(find.text('Supply room · Drawer'), findsOneWidget);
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
      expect(find.text('Supply room · Drawer'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Stapler');
      await tester.pumpAndSettle();
      expect(find.text('No items found'), findsOneWidget);
    },
  );
}
