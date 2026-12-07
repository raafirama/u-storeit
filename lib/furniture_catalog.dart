import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'furniture.dart';
import 'room_scene.dart';

class FurnitureCatalog extends StatefulWidget {
  const FurnitureCatalog({
    super.key,
    required this.previewKind,
    required this.onClose,
  });
  final ValueListenable<Furniture?> previewKind;
  final VoidCallback onClose;

  @override
  State<FurnitureCatalog> createState() => _FurnitureCatalogState();
}

class _FurnitureCatalogState extends State<FurnitureCatalog> {
  String term = '';
  @override
  Widget build(BuildContext context) {
    final choices = Furniture.values.where(
      (f) => f.label.toLowerCase().contains(term.trim().toLowerCase()),
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search furniture',
                ),
                onChanged: (v) => setState(() => term = v),
              ),
            ),
            IconButton(
              tooltip: 'Close catalog',
              onPressed: widget.onClose,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: choices.isEmpty
              ? const Center(child: Text('No furniture found'))
              : SingleChildScrollView(
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      final columns = (bounds.maxWidth / 92).floor().clamp(
                        1,
                        6,
                      );
                      final width =
                          (bounds.maxWidth - (columns - 1) * 6) / columns;
                      return Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final f in choices)
                            Draggable<Furniture>(
                              data: f,
                              dragAnchorStrategy: pointerDragAnchorStrategy,
                              onDragStarted: () =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              childWhenDragging: SizedBox(
                                width: width,
                                height: 78,
                                child: Center(child: Text(f.label)),
                              ),
                              feedback: ValueListenableBuilder<Furniture?>(
                                valueListenable: widget.previewKind,
                                builder: (_, kind, child) => Visibility(
                                  visible: kind != f,
                                  child: child!,
                                ),
                                child: Transform.translate(
                                  offset: const Offset(-32, -56),
                                  child: SizedBox(
                                    width: 64,
                                    height: 56,
                                    child: FurnitureThumbnail(kind: f),
                                  ),
                                ),
                              ),
                              child: SizedBox(
                                width: width,
                                height: 78,
                                child: Material(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(15),
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: FurnitureThumbnail(kind: f),
                                      ),
                                      Text(
                                        f.label,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium,
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
