import 'package:material_ui/material_ui.dart';

import 'furniture.dart';
import 'room_scene.dart';

class FurnitureCatalog extends StatefulWidget {
  const FurnitureCatalog({super.key});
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
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Furniture',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close catalog',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search furniture',
              ),
              onChanged: (v) => setState(() => term = v),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: choices.isEmpty
                  ? const ListTile(title: Text('No furniture found'))
                  : GridView.extent(
                      maxCrossAxisExtent: 138,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: 108,
                      shrinkWrap: true,
                      children: [
                        for (final f in choices)
                          Material(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(18),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => Navigator.pop(context, f),
                              child: Column(
                                children: [
                                  Expanded(child: FurnitureThumbnail(kind: f)),
                                  Text(
                                    f.label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium,
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
