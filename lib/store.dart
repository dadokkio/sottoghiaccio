import 'dart:ui' show PlatformDispatcher;

import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'i18n.dart';

/// Progressi e impostazioni salvati sul telefono.
class Store {
  static SharedPreferences? _prefs;
  static int best = 0;
  static int bestDepth = 0;
  static final Set<int> seen = {};

  static int mode = 0;
  static bool haptics = true;
  static bool showPath = true;
  static bool leftHanded = false;
  static bool swapButtons = false;

  static Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    best = p.getInt('best') ?? 0;
    bestDepth = p.getInt('bestDepth') ?? 0;
    Sfx.muted = p.getBool('muted') ?? false;
    haptics = p.getBool('haptics') ?? true;
    mode = p.getInt('mode') ?? 0;
    showPath = p.getBool('showPath') ?? true;
    leftHanded = p.getBool('leftHanded') ?? false;
    swapButtons = p.getBool('swapButtons') ?? false;
    final device = PlatformDispatcher.instance.locale.languageCode;
    final saved = p.getString('lang') ?? (device == 'it' ? 'it' : 'en');
    lang = saved == 'en' ? Lang.en : Lang.it;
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

  static void setMode(int v) {
    mode = v;
    _prefs?.setInt('mode', v);
  }

  static void setHaptics(bool v) {
    haptics = v;
    _prefs?.setBool('haptics', v);
  }

  static void setShowPath(bool v) {
    showPath = v;
    _prefs?.setBool('showPath', v);
  }

  static void setLeftHanded(bool v) {
    leftHanded = v;
    _prefs?.setBool('leftHanded', v);
  }

  static void setSwapButtons(bool v) {
    swapButtons = v;
    _prefs?.setBool('swapButtons', v);
  }

  static void setLang(Lang l) {
    lang = l;
    _prefs?.setString('lang', l.name);
  }

  static void markSeen(int special) {
    seen.add(special);
    _prefs?.setStringList('seen', [for (final s in seen) '$s']);
  }

  /// Cancella livelli sbloccati, record e presentazioni viste.
  static void resetProgress() {
    best = 0;
    bestDepth = 0;
    seen.clear();
    _prefs
      ?..remove('best')
      ..remove('bestDepth')
      ..remove('seen');
  }
}
