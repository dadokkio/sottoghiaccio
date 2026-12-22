import 'package:flutter_test/flutter_test.dart';
import 'package:sottoghiaccio/core/bot.dart';
import 'package:sottoghiaccio/core/game.dart';
import 'package:sottoghiaccio/core/levels.dart';

Game play(int level, int seed, [Skill skill = Skill.sharp]) {
  final g = Game(level, seed: seed);
  final bot = Bot(g, skill, seed: seed);
  while (g.playing && g.pieces < 400) {
    bot.tick(20);
    g.tick(20);
  }
  return g;
}

void main() {
  test('i livelli sono larghi 8 e nessuna riga parte già completa', () {
    for (final l in levels) {
      for (var i = 0; i < l.map.length; i++) {
        expect(l.map[i].length, cols);
        expect(l.row(i).every((t) => t != 0), isFalse);
      }
    }
  });

  test('nessun livello si vince stando fermi', () {
    for (var l = 0; l < levels.length; l++) {
      final p = Game(l, seed: 1).path(300);
      expect(p.isNotEmpty && p.last.y == rows - 1, isFalse,
          reason: 'livello ${l + 1}');
    }
  });

  test('ogni livello si può vincere', () {
    for (var l = 0; l < levels.length; l++) {
      var wins = 0;
      final causes = <Cause, int>{};
      for (var seed = 0; seed < 40; seed++) {
        final g = play(l, seed);
        if (g.status == Status.win) {
          wins++;
        } else {
          causes[g.cause] = (causes[g.cause] ?? 0) + 1;
        }
      }
      // ignore: avoid_print
      print('livello ${l + 1}: $wins vittorie su 40, sconfitte $causes');
      expect(wins, greaterThan(10), reason: 'livello ${l + 1}');
    }
  });

  test('stesso seme, stessi pezzi', () {
    final a = Game(4, seed: 7), b = Game(4, seed: 7);
    expect([for (final k in a.queue) k.shape], [for (final k in b.queue) k.shape]);
  });

  test('annulla riporta campo, pezzo e ossigeno', () {
    final g = Game(3, seed: 5);
    final before = [for (final r in g.grid) [...r]];
    final kind = g.piece.kind;
    g.drop();
    expect(g.pieces, 1);
    expect(g.undo(), isTrue);
    expect(g.grid, before);
    expect(g.piece.kind, kind);
    expect(g.pieces, 0);
    expect(g.undos, 2);
    expect(g.undo(), isFalse);
  });

  test('l’attacco aggiunge righe sul fondo e spinge in su', () {
    final g = Game(2, seed: 3);
    final y = g.diver.y;
    g.receiveRows(2);
    expect(g.diver.y, y - 2);
    expect(g.grid.last.where((t) => t == 0).length, 1);
    expect(g.playing, isTrue);
    g.receiveRows(rows);
    expect(g.status, Status.lose);
  });

  test('quello che sporge nel ghiaccio viene tagliato', () {
    final g = Game(0, seed: 4)..ice = 2;
    g.hold();
    final up = g.piece.moved(dy: -1);
    expect(g.fits(up), isTrue);
    g.piece = up;
    final before = g.grid.expand((r) => r).where((t) => t != 0).length;
    final inside = g.landing().cells.where((c) => c.$2 >= g.ice).length;
    g.drop();
    final after = g.grid.expand((r) => r).where((t) => t != 0).length;
    expect(after - before, lessThanOrEqualTo(inside));
  });

  test('senza spazio il pezzo si distrugge e la partita continua', () {
    final g = Game(0, seed: 3);
    for (var y = 0; y < 3; y++) {
      for (var x = 0; x < cols; x++) {
        if (x != 7) g.grid[y][x] = Cell.rubble;
      }
    }
    final placed = g.pieces;
    g.hold();
    expect(g.broken, isTrue);
    expect(g.playing, isTrue);
    g.tick(500);
    expect(g.pieces, placed + 1);
    expect(g.playing, isTrue);
  });

  test('diagnosi piovra', () {
    for (var seed = 0; seed < 6; seed++) {
      final g = play(9, seed);
      final bombs = g.grid.expand((r) => r).where((t) => t == Cell.bomb).length;
      // ignore: avoid_print
      print('seed $seed: ${g.status} ${g.cause} piovra ${g.octopus} casse esplosive in campo $bombs '
          'pezzi ${g.pieces} righe ${g.lines} palombara ${g.diver.x},${g.diver.y} ghiaccio ${g.ice} tempo ${(g.time / 1000).round()}s');
    }
  });

  test('la piovra si batte con le casse esplosive', () {
    final g = Game(9, seed: 2);
    expect(g.level.boss, isTrue);
    expect(g.octopus, 3);
    // Arrivare sul fondale non basta.
    g.diver = Diver(x: g.diver.x, y: rows - 1);
    g.tick(20);
    expect(g.status, isNot(Status.win));
  });

  test('il granchio cammina e la medusa scende', () {
    final g = Game(10, seed: 2);
    expect(g.critters.where((c) => c.kind == Kind.crab), isNotEmpty);
    final m = Game(12, seed: 2);
    for (var i = 0; i < 600; i++) {
      m.tick(20);
    }
    expect(m.critters.where((c) => c.kind == Kind.jelly), isNotEmpty);
  });
}
