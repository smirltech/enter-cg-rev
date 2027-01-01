import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/table_state.dart';

/// Keeps the [TableState] on the device.
class TableStore {
  static const _key = 'table';

  Future<TableState> load() async {
    try {
      final json = await SharedPreferencesAsync().getString(_key);
      if (json != null) {
        return TableState.fromJson(jsonDecode(json) as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('Saved table could not be read, starting afresh: $e');
    }
    return TableState();
  }

  Future<void> save(TableState table) async {
    try {
      await SharedPreferencesAsync().setString(
        _key,
        jsonEncode(table.toJson()),
      );
    } catch (e) {
      debugPrint('Table could not be saved: $e');
    }
  }
}
