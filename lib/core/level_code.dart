import 'dart:convert';

import 'levels.dart';

const _allowed = '#.vaicbpxk';

/// Livello in un codice corto da incollare in chat.
String encodeLevel(Level l) {
  final raw = [
    l.ice,
    l.air.round(),
    l.gravity.round(),
    l.current,
    l.dark ? 1 : 0,
    l.jelly ? 1 : 0,
    l.eel ? 1 : 0,
    l.map.join('/'),
  ].join(',');
  return 'SG1.${base64Url.encode(utf8.encode(raw)).replaceAll('=', '')}';
}

Level? decodeLevel(String code) {
  try {
    final c = code.trim();
    final at = c.indexOf('SG1.');
    if (at < 0) return null;
    var b = c.substring(at + 4).split(RegExp(r'\s')).first;
    while (b.length % 4 != 0) {
      b += '=';
    }
    final p = utf8.decode(base64Url.decode(b)).split(',');
    if (p.length != 8) return null;
    final map = p[7].split('/');
    if (map.isEmpty || map.length > 8) return null;
    for (final r in map) {
      if (r.length != 8 || !r.split('').every(_allowed.contains)) return null;
    }
    return makeLevel(
      map: map,
      ice: int.parse(p[0]),
      air: int.parse(p[1]),
      gravity: int.parse(p[2]),
      current: int.parse(p[3]),
      dark: p[4] == '1',
      jelly: p[5] == '1',
      eel: p[6] == '1',
    );
  } catch (_) {
    return null;
  }
}

/// Costruisce un livello dai valori dell'editor, dentro limiti sensati.
Level makeLevel({
  required List<String> map,
  required int ice,
  required int air,
  required int gravity,
  int current = 0,
  bool dark = false,
  bool jelly = false,
  bool eel = false,
}) =>
    Level(
      ice: ice.clamp(3, 9),
      air: air.clamp(40, 150).toDouble(),
      gravity: gravity.clamp(350, 1200).toDouble(),
      falling: const [Cell.glass, Cell.air, Cell.bubble, Cell.heat, Cell.pick],
      map: map,
      current: current.clamp(-1, 1),
      dark: dark,
      jelly: jelly,
      eel: eel,
      boss: map.any((r) => r.contains('x')),
    );
