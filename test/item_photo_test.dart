import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:u_storeit/inventory_item.dart';
import 'package:u_storeit/item_dialog.dart';

void main() {
  test(
    'old and photographed items with the same name restore independently',
    () {
      final saved = jsonEncode([
        const InventoryItem('Shirt'),
        const InventoryItem('Shirt', photo: 'item-1-2'),
      ]);
      final items = (jsonDecode(saved) as List)
          .map(InventoryItem.fromJson)
          .toList();
      expect(items.map((i) => i.name), ['Shirt', 'Shirt']);
      expect(items.map((i) => i.photo), [null, 'item-1-2']);
    },
  );

  testWidgets('choose, cancel replacement, and remove an item photo', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 850);
    addTearDown(tester.view.reset);
    InventoryItem? saved;
    final sources = <ImageSource>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              child: const Text('Open'),
              onPressed: () async {
                saved = await showItemDialog(
                  context,
                  'Item',
                  'Save',
                  initial: saved,
                  photoPicker: (source) async {
                    sources.add(source);
                    return source == ImageSource.gallery ? 'item-1-2' : null;
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Open'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 330);
    await tester.enterText(find.byType(TextFormField), 'Fortnite shirt');
    await tester.pumpAndSettle();
    expect(find.text('Gallery').hitTestable(), findsOneWidget);
    expect(find.text('Camera').hitTestable(), findsOneWidget);
    await tap(find.text('Gallery'));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tap(find.text('Camera'));
    await tap(find.text('Save'));
    expect(sources, [ImageSource.gallery, ImageSource.camera]);
    expect(saved?.name, 'Fortnite shirt');
    expect(saved?.photo, 'item-1-2');
    await tap(find.text('Open'));
    await tap(find.text('Remove photo'));
    await tap(find.text('Save'));
    expect(saved?.name, 'Fortnite shirt');
    expect(saved?.photo, isNull);
  });
}
