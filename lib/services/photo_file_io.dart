import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<File> get _file async =>
    File('${(await getApplicationSupportDirectory()).path}/background');

Future<Uint8List?> readPhoto() async {
  final file = await _file;
  return await file.exists() ? file.readAsBytes() : null;
}

Future<void> writePhoto(Uint8List photo) async =>
    (await _file).writeAsBytes(photo, flush: true);
