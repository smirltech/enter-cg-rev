import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'photo_file_web.dart' if (dart.library.io) 'photo_file_io.dart';

/// The player's own background, copied so that it stays even if the original
/// picture is deleted.
class PhotoStore {
  Future<Uint8List?> load() async {
    try {
      return await readPhoto();
    } catch (e) {
      debugPrint('Photo could not be read: $e');
      return null;
    }
  }

  /// Opens the phone's gallery. Null when the player changes their mind.
  Future<Uint8List?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }

  Future<void> save(Uint8List photo) async {
    try {
      await writePhoto(photo);
    } catch (e) {
      debugPrint('Photo could not be kept: $e');
    }
  }
}
