import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

const _key = 'background';

Future<Uint8List?> readPhoto() async {
  final text = await SharedPreferencesAsync().getString(_key);
  return text == null ? null : base64Decode(text);
}

Future<void> writePhoto(Uint8List photo) =>
    SharedPreferencesAsync().setString(_key, base64Encode(photo));
