import 'package:material_ui/material_ui.dart';

enum Furniture {
  drawer('Drawer', Icons.inventory_2_outlined),
  cabinet('Cabinet', Icons.door_sliding_outlined),
  shelf('Shelf', Icons.shelves),
  desk('Desk', Icons.desk_outlined),
  bed('Bed', Icons.bed_outlined),
  sofa('Sofa', Icons.weekend_outlined);

  const Furniture(this.label, this.icon);
  final String label;
  final IconData icon;
}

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
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (choices.isEmpty)
                    const ListTile(title: Text('No furniture found')),
                  for (final f in choices)
                    ListTile(
                      leading: Icon(f.icon),
                      title: Text(f.label),
                      trailing: const Icon(Icons.add),
                      onTap: () => Navigator.pop(context, f),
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
