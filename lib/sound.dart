import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class Sound {
  Sound(this.enabled);
  bool enabled;
  final _players = <String, AudioPlayer>{};

  // Audio may be blocked until a browser gesture. Gameplay never waits on it.
  void _try(Future<void> Function() operation) {
    unawaited(
      operation().catchError((Object error) {
        debugPrint('Audio unavailable: $error');
      }),
    );
  }

  void play(String name, {double volume = .6}) {
    if (!enabled) return;
    _try(() async {
      final player = _players.putIfAbsent(name, AudioPlayer.new);
      if (name == 'night') await player.setReleaseMode(ReleaseMode.loop);
      if (enabled && _players[name] == player) {
        await player.play(AssetSource('sounds/$name.wav'), volume: volume);
      }
    });
  }

  void stop() {
    for (final player in _players.values) {
      _try(player.stop);
    }
  }

  void vibrate({bool strong = false}) {
    if (!kIsWeb) {
      _try(strong ? HapticFeedback.heavyImpact : HapticFeedback.lightImpact);
    }
  }

  void dispose() {
    for (final player in _players.values) {
      _try(player.dispose);
    }
    _players.clear();
  }
}
