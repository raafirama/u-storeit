import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'inventory_item.dart';
import 'item_emoji.dart';
import 'item_photos_stub.dart' if (dart.library.io) 'item_photos_io.dart';

export 'item_photos_stub.dart'
    if (dart.library.io) 'item_photos_io.dart'
    show supportsItemPhotos;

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
          if (busy) return;
          FocusScope.of(context).unfocus();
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
                autofocus: initial == null,
                initialValue: name,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'Item name'),
                onChanged: (value) => name = value,
                onFieldSubmitted: (_) => submit(),
              ),
              if (supportsItemPhotos || photoPicker != null) ...[
                if (photo != null)
                  Row(
                    children: [
                      ItemPicture(InventoryItem(name, photo: photo), size: 56),
                      const SizedBox(width: 8),
                      Flexible(
                        child: TextButton(
                          onPressed: busy
                              ? null
                              : () => refresh(() {
                                  photo = null;
                                  error = null;
                                }),
                          child: const Text('Remove photo'),
                        ),
                      ),
                    ],
                  )
                else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'Photo (optional)',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 19),
                      label: const Text('Gallery'),
                      onPressed: busy ? null : () => pick(ImageSource.gallery),
                    ),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      icon: const Icon(Icons.photo_camera_outlined, size: 19),
                      label: const Text('Camera'),
                      onPressed: busy ? null : () => pick(ImageSource.camera),
                    ),
                  ],
                ),
                if (busy) const LinearProgressIndicator(),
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
