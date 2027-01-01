import '../game/table_state.dart';
import 'game_audio.dart';
import 'table_store.dart';

/// What every screen needs: the saved table, its storage and the sounds.
class Session {
  Session({required this.table, required this.store, required this.audio}) {
    audio.setMusicVolume(table.musicVolume);
    audio.setClickVolume(table.clickVolume);
  }

  final TableState table;
  final TableStore store;
  final GameAudio audio;

  void save() => store.save(table);
}
