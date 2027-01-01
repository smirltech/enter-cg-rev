import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Music { menu, table }

/// The sounds of the game. One that is heard often has several recordings, so
/// that it never sounds like a machine.
enum Sound {
  tap(['tap']),
  pick(['pick']),
  unpick(['unpick']),
  place(['place1', 'place2', 'place3', 'place4']),
  slide(['slide1', 'slide2', 'slide3', 'slide4']),
  shuffle(['shuffle']),
  refuse(['refuse']),
  attack(['attack']),
  suit(['suit']),
  handWon(['hand_won'], seconds: 3),
  handLost(['hand_lost'], seconds: 3),
  gameWon(['game_won'], seconds: 6),
  gameLost(['game_lost'], seconds: 5);

  const Sound(this.files, {this.seconds = 0});
  final List<String> files;

  /// For a tune: how long the music stays low to let it be heard.
  final int seconds;
}

/// Silent base class, used as is by the tests.
class GameAudio {
  Future<void> init() async {}
  void playMusic(Music track) {}

  /// Lowers the music while a panel covers the table.
  void softenMusic(bool soft) {}
  void setMusicVolume(double volume) {}
  void setSoundVolume(double volume) {}
  void play(Sound sound) {}
  void suspend() {}
  void resume() {}

  /// Browsers refuse to play anything before the first touch.
  void onFirstTouch() {}
}

class DeviceAudio extends GameAudio {
  final _music = AudioPlayer(playerId: 'music');
  final _sounds = {
    for (final s in Sound.values)
      s: [for (final f in s.files) AudioPlayer(playerId: f)],
  };
  final Map<Sound, int> _next = {};
  final Random _random = Random();

  Music? _track;
  double _musicVolume = 0;
  double _soundVolume = 0;
  bool _suspended = false;
  bool _soft = false;

  /// The music stays low while this runs.
  Timer? _tune;

  /// The music fades instead of jumping: [_level] walks towards [_target].
  double _level = 0;
  Timer? _fade;
  static const _tick = Duration(milliseconds: 50);

  double get _target => _tune != null ? 0.15 : (_soft ? 0.45 : 1);

  /// Music commands run one after the other, so that the last one wins. The
  /// time limit matters in browsers, where a blocked player may never answer.
  Future<void> _musicQueue = Future.value();

  @override
  Future<void> init() async {
    // Without this, each sound would take the audio focus from the music.
    await _guard(
      () => AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      ),
    );
    await _guard(() => _music.setReleaseMode(ReleaseMode.loop));
    // One sound that cannot be loaded does not silence the others.
    await Future.wait([
      for (final MapEntry(key: sound, value: players) in _sounds.entries)
        for (final (i, player) in players.indexed)
          _guard(() async {
            if (sound.seconds == 0) {
              await player.setPlayerMode(PlayerMode.lowLatency);
            }
            await player.setReleaseMode(ReleaseMode.stop);
            await player.setSource(AssetSource('audio/${sound.files[i]}.mp3'));
          }),
    ]);
  }

  @override
  void playMusic(Music track) {
    if (track == _track) return;
    _track = track;
    _startMusic();
  }

  void _startMusic() => _queue(() async {
    final track = _track;
    if (track == null || _suspended) return;
    _fade?.cancel();
    _fade = null;
    _level = 0;
    await _music.play(AssetSource('audio/${track.name}.mp3'), volume: 0);
    _startFade();
  });

  void _startFade() {
    if (_level == _target) return;
    _fade ??= Timer.periodic(_tick, (_) {
      final step = _target > _level ? 0.05 : 0.12;
      _level = _target > _level
          ? min(_target, _level + step)
          : max(_target, _level - step);
      if (_level == _target) {
        _fade?.cancel();
        _fade = null;
      }
      _applyMusicVolume();
    });
  }

  void _applyMusicVolume() =>
      _guard(() => _music.setVolume(_musicVolume * _level));

  void _queue(Future<void> Function() action) => _musicQueue = _musicQueue.then(
    (_) => _guard(() => action().timeout(const Duration(seconds: 2))),
  );

  @override
  void softenMusic(bool soft) {
    if (soft == _soft) return;
    _soft = soft;
    _startFade();
  }

  @override
  void setMusicVolume(double volume) {
    _musicVolume = volume;
    _applyMusicVolume();
  }

  @override
  void setSoundVolume(double volume) => _soundVolume = volume;

  @override
  void play(Sound sound) {
    if (_suspended || _soundVolume == 0) return;
    if (sound.seconds > 0) {
      _tune?.cancel();
      _tune = Timer(Duration(seconds: sound.seconds), () {
        _tune = null;
        _startFade();
      });
      _startFade();
    }
    _guard(() async {
      final players = _sounds[sound]!;
      final turn = _next[sound] ?? _random.nextInt(players.length);
      _next[sound] = (turn + 1) % players.length;
      final player = players[turn];
      await player.stop();
      await player.setVolume(_soundVolume);
      await player.resume();
    });
  }

  @override
  void suspend() {
    _suspended = true;
    _queue(_music.pause);
  }

  @override
  void resume() {
    if (!_suspended) return;
    _suspended = false;
    _queue(() async {
      if (!_suspended) await _music.resume();
    });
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
