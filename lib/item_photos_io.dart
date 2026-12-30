import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

bool get supportsItemPhotos => Platform.isAndroid || Platform.isIOS;
Directory? _directory;
final _filename = RegExp(r'^item-[0-9]+-[0-9]+$');

Future<Directory> _photoDirectory() async {
  final base = await getApplicationSupportDirectory();
  return _directory ??= await Directory('${base.path}/item-photos')
      .create(recursive: true);
}

Future<void> prepareItemPhotos(Set<String> used) async {
  if (!supportsItemPhotos) return;
  final directory = await _photoDirectory();
  await for (final entry in directory.list(followLinks: false)) {
    final key = entry.uri.pathSegments.last;
    if (entry is File && _filename.hasMatch(key) && !used.contains(key)) {
      await entry.delete();
    }
  }
}

Future<String?> pickItemPhoto(ImageSource source) async {
  final image = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 78,
    requestFullMetadata: false,
  );
  if (image == null) return null;
  final dir = await _photoDirectory();
  final key =
      'item-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';
  await image.saveTo('${dir.path}/$key');
  return key;
}

ImageProvider? itemPhotoProvider(String key) {
  final dir = _directory;
  if (dir == null || !_filename.hasMatch(key)) return null;
  return FileImage(File('${dir.path}/$key'));
}
