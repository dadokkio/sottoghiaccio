import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sottoghiaccio/core/floors.dart';
import 'package:sottoghiaccio/core/game.dart';
import 'package:sottoghiaccio/core/levels.dart';
import 'package:sottoghiaccio/core/perks.dart';

void main() {
  test('i piani generati sono validi e non si vincono da fermi', () {
    final rnd = Random(4);
    final sw = Stopwatch()..start();
    for (var d = 0; d < 15; d++) {
      final l = makeFloor(d, rnd);
      for (var i = 0; i < l.map.length; i++) {
        expect(l.map[i].length, cols);
        expect(l.row(i).every((t) => t != 0), isFalse, reason: 'piano $d');
      }
      final p = Game.custom(l, seed: 1).path(300);
      expect(p.isNotEmpty && p.last.y == rows - 1, isFalse, reason: 'piano $d');
    }
    // ignore: avoid_print
    print('15 piani generati in ${sw.elapsedMilliseconds} ms');
  });

  test('i potenziamenti cambiano le regole', () {
    final perks = Perks()
      ..add(Perk.signal)
      ..add(Perk.slowIce);
    final g = Game.custom(levels[0], seed: 2, perks: perks);
    expect(g.signals, 5);
    expect(g.left, levels[0].ice + 1);
    expect(perks.offer(Random(1)).length, 3);
    perks
      ..add(Perk.crates)
      ..add(Perk.chain);
    expect(perks.offer(Random(1)), isNot(contains(Perk.crates)));
  });
}
