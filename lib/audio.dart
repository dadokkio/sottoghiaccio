import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Suoni brevi. Se l'audio non parte il gioco va avanti lo stesso.
class Sfx {
  static const _names = [
    'move', 'rotate', 'lock', 'ice', 'glass', 'crate', 'bubble', 'lost', //
    'line', 'lines', 'sos', 'low', 'win', 'lose', 'signal',
  ];
  static final Map<String, AudioPool> _pools = {};
  static bool muted = false;

  static Future<void> load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
      for (final n in _names) {
        _pools[n] = await AudioPool.createFromAsset(
          path: 'sounds/$n.wav',
          maxPlayers: 3,
        );
      }
    } catch (e) {
      debugPrint('Audio non disponibile: $e');
    }
  }

  static void play(String name) {
    if (muted) return;
    _pools[name]?.start().ignore();
  }
}
