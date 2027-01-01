import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Music {
  title('bg0'),
  game('bg1'),
  pause('bg2'),
  options('bg3');

  const Music(this.file);
  final String file;
}

enum Click {
  play('clic1'),
  pick('clic0');

  const Click(this.file);
  final String file;
}

/// Silent base class, used as is by the tests.
class GameAudio {
  Future<void> init() async {}
  void playMusic(Music track) {}
  void setMusicVolume(double volume) {}
  void setClickVolume(double volume) {}
  void click(Click sound) {}
  void suspend() {}
  void resume() {}

  /// Browsers refuse to play anything before the first touch.
  void onFirstTouch() {}
}

class DeviceAudio extends GameAudio {
  final _music = AudioPlayer(playerId: 'music');
  final _clicks = {
    for (final c in Click.values) c: AudioPlayer(playerId: c.file),
  };
  Music? _track;
  double _musicVolume = 0;
  double _clickVolume = 0;
  bool _suspended = false;

  /// Music commands run one after the other, so that the last one wins. The
  /// time limit matters in browsers, where a blocked player may never answer.
  Future<void> _musicQueue = Future.value();

  @override
  Future<void> init() => _guard(() async {
    // Without this, each click would take the audio focus from the music.
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    await _music.setReleaseMode(ReleaseMode.loop);
    for (final MapEntry(key: sound, value: player) in _clicks.entries) {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource('audio/${sound.file}.mp3'));
    }
  });

  @override
  void playMusic(Music track) {
    if (track == _track) return;
    _track = track;
    _startMusic();
  }

  void _startMusic() => _queue(() async {
    final track = _track;
    if (track == null || _suspended) return;
    await _music.play(
      AssetSource('audio/${track.file}.mp3'),
      volume: _musicVolume,
    );
  });

  void _queue(Future<void> Function() action) => _musicQueue = _musicQueue.then(
    (_) => _guard(() => action().timeout(const Duration(seconds: 2))),
  );

  @override
  void setMusicVolume(double volume) {
    _musicVolume = volume;
    _guard(() => _music.setVolume(volume));
  }

  @override
  void setClickVolume(double volume) => _clickVolume = volume;

  @override
  void click(Click sound) => _guard(() async {
    final player = _clicks[sound]!;
    await player.stop();
    await player.setVolume(_clickVolume);
    await player.resume();
  });

  @override
  void suspend() {
    _suspended = true;
    _queue(_music.pause);
  }

  @override
  void resume() {
    if (!_suspended) return;
    _suspended = false;
    _startMusic();
  }

  @override
  void onFirstTouch() {
    if (kIsWeb) _startMusic();
  }

  /// A sound that fails must never stop the game.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Audio: $e');
    }
  }
}
