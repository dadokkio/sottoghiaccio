import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Musica di sottofondo: un brano per la profondità, uno che sale col pericolo.
class Music {
  static final AudioPlayer _base = AudioPlayer();
  static final AudioPlayer _danger = AudioPlayer();
  static bool enabled = true;
  static String? _track;
  static double _level = 0;
  static double _sent = -1;

  static Future<void> start(String track) async {
    if (!enabled || _track == track) return;
    _track = track;
    _level = 0;
    _sent = -1;
    try {
      await _base.setReleaseMode(ReleaseMode.loop);
      await _danger.setReleaseMode(ReleaseMode.loop);
      await _base.play(AssetSource('music/$track.wav'), volume: .45);
      await _danger.play(AssetSource('music/danger.wav'), volume: 0);
    } catch (e) {
      debugPrint('Musica non disponibile: $e');
    }
  }

  /// `k` da 0 (tranquillo) a 1 (ghiaccio addosso). Va chiamata spesso.
  static void danger(double k) {
    if (_track == null) return;
    _level += (k.clamp(0.0, 1.0) - _level) * .04;
    if ((_level - _sent).abs() < .03) return;
    _sent = _level;
    _base.setVolume(.45 * (1 - _level * .6)).ignore();
    _danger.setVolume(.5 * _level).ignore();
  }

  static Future<void> pause() async {
    try {
      await _base.pause();
      await _danger.pause();
    } catch (_) {}
  }

  static Future<void> resume() async {
    if (_track == null || !enabled) return;
    try {
      await _base.resume();
      await _danger.resume();
    } catch (_) {}
  }

  static Future<void> stop() async {
    _track = null;
    try {
      await _base.stop();
      await _danger.stop();
    } catch (_) {}
  }
}
