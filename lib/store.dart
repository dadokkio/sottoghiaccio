import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';

/// Progressi e impostazioni salvati sul telefono.
class Store {
  static SharedPreferences? _prefs;
  static int best = 0;
  static int bestDepth = 0;
  static final Set<int> seen = {};

  static Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    best = p.getInt('best') ?? 0;
    bestDepth = p.getInt('bestDepth') ?? 0;
    Sfx.muted = p.getBool('muted') ?? false;
    seen.addAll((p.getStringList('seen') ?? []).map(int.parse));
  }

  static void reached(int level) {
    if (level <= best) return;
    best = level;
    _prefs?.setInt('best', best);
  }

  static void reachedDepth(int d) {
    if (d <= bestDepth) return;
    bestDepth = d;
    _prefs?.setInt('bestDepth', d);
  }

  static void setMuted(bool v) {
    Sfx.muted = v;
    _prefs?.setBool('muted', v);
  }

  static void markSeen(int special) {
    seen.add(special);
    _prefs?.setStringList('seen', [for (final s in seen) '$s']);
  }
}
