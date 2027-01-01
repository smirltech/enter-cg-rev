import '../game/table_state.dart';
import 'game_audio.dart';
import 'photo_store.dart';
import 'table_store.dart';

/// What every screen needs: the saved table, its storage and the sounds.
class Session {
  Session({
    required this.table,
    required this.store,
    required this.audio,
    PhotoStore? photos,
  }) : photos = photos ?? PhotoStore() {
    audio.setMusicVolume(table.musicVolume);
    audio.setSoundVolume(table.clickVolume);
  }

  final TableState table;
  final TableStore store;
  final GameAudio audio;
  final PhotoStore photos;

  void save() => store.save(table);
}
