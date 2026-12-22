import 'dart:math';

import 'bot.dart';
import 'game.dart';
import 'levels.dart';

/// Un piano della discesa: prova qualche mappa e tiene la prima che l'IA
/// riesce a finire, così ogni piano è risolvibile.
Level makeFloor(int depth, Random rnd) {
  Level? fallback;
  for (var attempt = 0; attempt < 8; attempt++) {
    final l = _draft(depth, rnd);
    final p = Game.custom(l, seed: 1).path(300);
    if (p.isNotEmpty && p.last.y == rows - 1) continue; // si vincerebbe da fermi
    fallback ??= l;
    if (_beatable(l, rnd.nextInt(1 << 30))) return l;
  }
  return fallback ?? levels[min(depth, levels.length - 1)];
}

bool _beatable(Level l, int seed) {
  final g = Game.custom(l, seed: seed);
  final bot = Bot(g, Skill.sharp, seed: seed);
  while (g.playing && g.pieces < 120) {
    bot.tick(20);
    g.tick(20);
  }
  return g.status == Status.win;
}

Level _draft(int depth, Random rnd) {
  final int height = 3 + min<int>(4, depth ~/ 2);
  final map = <List<String>>[];
  for (var r = 0; r < height; r++) {
    final row = List<String>.filled(cols, '#');
    final gaps = r == 0 ? 3 + rnd.nextInt(3) : 1 + rnd.nextInt(2);
    for (var i = 0; i < gaps; i++) {
      row[rnd.nextInt(cols)] = '.';
    }
    // La palombara parte in colonna 1: deve atterrare sopra le macerie.
    if (r == 0) row[1] = '#';
    for (var x = 0; x < cols; x++) {
      if (row[x] != '#' || (r == 0 && x == 1)) continue;
      final roll = rnd.nextDouble();
      if (roll < .1) {
        row[x] = 'v';
      } else if (depth >= 5 && roll < .13) {
        row[x] = 'c';
      }
    }
    if (!row.contains('.')) row[2 + rnd.nextInt(cols - 2)] = '.';
    map.add(row);
  }
  final extras = [
    if (depth >= 1) 'a',
    if (depth >= 2 && rnd.nextBool()) 'i',
    if (depth >= 3 && rnd.nextBool()) 'p',
    if (depth >= 4 && rnd.nextBool()) 'b',
    if (depth >= 7) 'a',
  ];
  for (final e in extras) {
    for (var tries = 0; tries < 20; tries++) {
      final r = rnd.nextInt(height), x = rnd.nextInt(cols);
      if (map[r][x] == '#' && !(r == 0 && x == 1)) {
        map[r][x] = e;
        break;
      }
    }
  }
  // Granchio su un varco della prima riga.
  if (depth >= 4 && rnd.nextDouble() < .4) {
    final gaps = [for (var x = 0; x < cols; x++) if (map[0][x] == '.') x];
    if (gaps.length >= 2) map[0][gaps[rnd.nextInt(gaps.length)]] = 'k';
  }
  // Ogni dieci piani, la piovra: tre casse esplosive sempre più in basso.
  final boss = (depth + 1) % 10 == 0;
  if (boss) {
    for (final r in [0, height ~/ 2, height - 1]) {
      final spots = [
        for (var x = 0; x < cols; x++)
          if (map[r][x] == '#' && !(r == 0 && x == 1)) x,
      ];
      if (spots.isNotEmpty) map[r][spots[rnd.nextInt(spots.length)]] = 'x';
    }
  }
  return Level(
    boss: boss,
    jelly: depth >= 5 && rnd.nextDouble() < .35,
    current: depth >= 6 && rnd.nextDouble() < .3 ? (rnd.nextBool() ? 1 : -1) : 0,
    eel: depth >= 7 && rnd.nextDouble() < .3,
    dark: depth >= 8 && rnd.nextDouble() < .25,
    ice: max<int>(3, 6 - depth ~/ 3),
    air: max(50.0, 78 - depth * 2.0),
    gravity: max(420.0, 1000 - depth * 45.0),
    falling: [
      Cell.glass,
      if (depth >= 1) Cell.air,
      if (depth >= 2) Cell.heat,
      if (depth >= 3) Cell.pick,
      if (depth >= 4) Cell.bubble,
    ],
    map: [for (final r in map) r.join()],
  );
}
