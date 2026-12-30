import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

bool get supportsItemPhotos => false;
Future<void> prepareItemPhotos(Set<String> used) async {}
Future<String?> pickItemPhoto(ImageSource source) async => null;
ImageProvider? itemPhotoProvider(String key) => null;
