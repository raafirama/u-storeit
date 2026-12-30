import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'inventory_item.dart';
import 'item_emoji.dart';
import 'item_photos_stub.dart' if (dart.library.io) 'item_photos_io.dart';

class ItemPicture extends StatelessWidget {
  const ItemPicture(this.item, {required this.size, super.key});
  final InventoryItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Text(
      itemEmoji(item.name),
      style: TextStyle(fontSize: size * .65),
    );
    final photo = item.photo == null ? null : itemPhotoProvider(item.photo!);
    if (photo == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .24),
      child: Image(
        image: ResizeImage.resizeIfNeeded(
          (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
          null,
          photo,
        ),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

Future<InventoryItem?> showItemDialog(
  BuildContext context,
  String title,
  String action, {
  InventoryItem? initial,
  Future<String?> Function(ImageSource)? photoPicker,
}) {
  var name = initial?.name ?? '';
  var photo = initial?.photo;
  var busy = false;
  String? error;
  return showDialog<InventoryItem>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) {
        Future<void> pick(ImageSource source) async {
          refresh(() {
            busy = true;
            error = null;
          });
          try {
            final result = await (photoPicker ?? pickItemPhoto)(source);
            if (context.mounted && result != null) photo = result;
          } catch (_) {
            error =
                'Could not load the photo. Try again or save with an emoji.';
          } finally {
            if (context.mounted) refresh(() => busy = false);
          }
        }

        void submit() {
          if (!busy && name.trim().isNotEmpty) {
            Navigator.pop(context, InventoryItem(name.trim(), photo: photo));
          }
        }

        return AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                autofocus: true,
                initialValue: name,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'Item name'),
                onChanged: (value) => name = value,
                onFieldSubmitted: (_) => submit(),
              ),
              if (supportsItemPhotos || photoPicker != null) ...[
                if (photo != null)
                  ItemPicture(InventoryItem(name, photo: photo), size: 72),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Take photo',
                      icon: const Icon(Icons.photo_camera_outlined),
                      onPressed: busy ? null : () => pick(ImageSource.camera),
                    ),
                    IconButton(
                      tooltip: 'Choose photo',
                      icon: const Icon(Icons.photo_library_outlined),
                      onPressed: busy ? null : () => pick(ImageSource.gallery),
                    ),
                    if (photo != null)
                      IconButton(
                        tooltip: 'Remove photo',
                        icon: const Icon(Icons.close),
                        onPressed: busy
                            ? null
                            : () => refresh(() => photo = null),
                      ),
                  ],
                ),
                if (error != null) Text(error!),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: busy ? null : submit, child: Text(action)),
          ],
        );
      },
    ),
  );
}
