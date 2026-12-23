import 'dart:ui' show PlatformDispatcher;

import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'i18n.dart';
import 'music.dart';

/// Progressi e impostazioni salvati sul telefono.
class Store {
  static SharedPreferences? _prefs;
  static int best = 0;
  static int bestDepth = 0;
  static final Set<int> seen = {};

  /// Stelle per livello, come maschera di 3 bit.
  static final Map<int, int> stars = {};
  static final Map<String, int> stats = {};
  static final Map<String, String> daily = {};
  static final Set<String> trophies = {};

  static int mode = 0;
  static String suit = 'classic';
  static String seabed = 'lagoon';
  static final Set<String> owned = {'classic', 'lagoon'};
  static bool haptics = true;
  static bool tutorialDone = false;
  static String nickname = '';

  /// Partecipa alle classifiche online (scelta esplicita).
  static bool ranked = false;

  /// Giorni della sfida (aaaammgg) mandati alle classifiche, per poterli
  /// togliere tutti quando si esce.
  static final Set<String> rankedDays = {};

  /// Livelli dell'editor: nome e codice.
  static final List<(String, String)> myLevels = [];
  static bool showPath = true;
  static bool leftHanded = false;
  static bool swapButtons = false;

  static Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    best = p.getInt('best') ?? 0;
    bestDepth = p.getInt('bestDepth') ?? 0;
    Sfx.muted = p.getBool('muted') ?? false;
    haptics = p.getBool('haptics') ?? true;
    Music.enabled = p.getBool('music') ?? true;
    tutorialDone = p.getBool('tutorialDone') ?? false;
    nickname = p.getString('nickname') ?? '';
    ranked = p.getBool('ranked') ?? false;
    rankedDays.addAll(p.getStringList('rankedDays') ?? []);
    for (final e in p.getStringList('myLevels') ?? <String>[]) {
      final i = e.indexOf('|');
      if (i > 0) myLevels.add((e.substring(0, i), e.substring(i + 1)));
    }
    mode = p.getInt('mode') ?? 0;
    suit = p.getString('suit') ?? 'classic';
    seabed = p.getString('seabed') ?? 'lagoon';
    owned.addAll(p.getStringList('owned') ?? []);
    showPath = p.getBool('showPath') ?? true;
    leftHanded = p.getBool('leftHanded') ?? false;
    swapButtons = p.getBool('swapButtons') ?? false;
    final device = PlatformDispatcher.instance.locale.languageCode;
    final saved = p.getString('lang') ?? (device == 'it' ? 'it' : 'en');
    lang = saved == 'en' ? Lang.en : Lang.it;
    seen.addAll((p.getStringList('seen') ?? []).map(int.parse));
    for (final e in p.getStringList('stars') ?? <String>[]) {
      final [l, m] = e.split(':');
      stars[int.parse(l)] = int.parse(m);
    }
    for (final k in p.getKeys()) {
      if (k.startsWith('stat_')) stats[k.substring(5)] = p.getInt(k) ?? 0;
      if (k.startsWith('daily_')) daily[k.substring(6)] = p.getString(k) ?? '';
    }
    trophies.addAll(p.getStringList('trophies') ?? []);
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

  static void setMusic(bool v) {
    Music.enabled = v;
    _prefs?.setBool('music', v);
    if (!v) Music.stop();
  }

  static void setNickname(String v) {
    nickname = v;
    _prefs?.setString('nickname', v);
  }

  static void setRanked(bool v) {
    ranked = v;
    _prefs?.setBool('ranked', v);
  }

  static void addRankedDay(String key) {
    if (rankedDays.add(key)) {
      _prefs?.setStringList('rankedDays', rankedDays.toList());
    }
  }

  static void forgetRankedDays(Iterable<String> keys) {
    rankedDays.removeAll(keys.toList());
    _prefs?.setStringList('rankedDays', rankedDays.toList());
  }

  static void finishTutorial() {
    tutorialDone = true;
    _prefs?.setBool('tutorialDone', true);
  }

  static void saveMyLevels() => _prefs?.setStringList(
      'myLevels', [for (final (n, c) in myLevels) '$n|$c']);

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

  static int starsOf(int level) => stars[level] ?? 0;

  static int get totalStars => [
        for (final m in stars.values) m.toRadixString(2).replaceAll('0', '').length,
      ].fold(0, (a, b) => a + b);

  /// Salva le stelle prese, senza perdere quelle vecchie. Restituisce le nuove.
  static int addStars(int level, int mask) {
    final old = starsOf(level);
    final now = old | mask;
    stars[level] = now;
    _prefs?.setStringList(
        'stars', [for (final e in stars.entries) '${e.key}:${e.value}']);
    return now & ~old;
  }

  static int get pearls => stat('pearls');

  /// Compra con le perle. Falso se non bastano.
  static bool buy(String id, int price) {
    if (owned.contains(id)) return true;
    if (pearls < price) return false;
    setStat('pearls', pearls - price);
    owned.add(id);
    _prefs?.setStringList('owned', owned.toList());
    return true;
  }

  static void wear(String id) {
    suit = id;
    _prefs?.setString('suit', id);
  }

  static void setSeabed(String id) {
    seabed = id;
    _prefs?.setString('seabed', id);
  }

  static int stat(String name) => stats[name] ?? 0;

  static void addStat(String name, [int by = 1]) => setStat(name, stat(name) + by);

  static void setStat(String name, int value) {
    stats[name] = value;
    _prefs?.setInt('stat_$name', value);
  }

  static void maxStat(String name, int value) {
    if (value > stat(name)) setStat(name, value);
  }

  static String? dailyResult(String key) => daily[key];

  static void saveDaily(String key, String result) {
    daily[key] = result;
    _prefs?.setString('daily_$key', result);
  }

  static void unlock(String id) {
    trophies.add(id);
    _prefs?.setStringList('trophies', trophies.toList());
  }

  /// Cancella livelli sbloccati, record e presentazioni viste.
  static void resetProgress() {
    best = 0;
    bestDepth = 0;
    seen.clear();
    stars.clear();
    stats.clear();
    daily.clear();
    trophies.clear();
    final p = _prefs;
    if (p == null) return;
    for (final k in p.getKeys().toList()) {
      if (k == 'best' ||
          k == 'bestDepth' ||
          k == 'seen' ||
          k == 'stars' ||
          k == 'trophies' ||
          k.startsWith('stat_') ||
          k.startsWith('daily_')) {
        p.remove(k);
      }
    }
  }
}
