import 'package:flutter_test/flutter_test.dart';
import 'package:sottoghiaccio/core/daily.dart';
import 'package:sottoghiaccio/core/game.dart';
import 'package:sottoghiaccio/core/level_code.dart';
import 'package:sottoghiaccio/core/levels.dart';
import 'package:sottoghiaccio/core/stars.dart';
import 'package:sottoghiaccio/i18n.dart';

void main() {
  test('la sfida del giorno è uguale per tutti', () {
    final a = Daily(DateTime(2026, 12, 22)), b = Daily(DateTime(2026, 12, 22));
    expect(a.level.map, b.level.map);
    expect(Daily(DateTime(2026, 12, 23)).level.map, isNot(a.level.map));
  });

  test('il risultato si salva e si condivide', () {
    const r = DailyResult(
        won: true, pieces: 23, crates: 2, seconds: 94, depth: 1);
    final back = DailyResult.decode(r.encode())!;
    expect(back.pieces, 23);
    expect(back.won, isTrue);
    final text = r.share('22/12', tr);
    expect(text, contains('🟨' * 10));
    expect(text, contains('1:34'));
  });

  test('stelle', () {
    final g = Game(0, seed: 1);
    expect(Stars.of(g, 99).mask, 0);
    g.status = Status.win;
    expect(Stars.of(g, 99).won, isTrue);
    expect(Stars.of(g, 99).quick, isTrue);
    expect(Stars.of(g, -1).quick, isFalse);
    expect(parFor(0), greaterThan(3));
  });

  test('il codice di un livello va e torna', () {
    final l = makeLevel(
        map: ['##....##', '#k.x.v##', '#.######'],
        ice: 4,
        air: 80,
        gravity: 600,
        current: -1,
        dark: true);
    final back = decodeLevel('guarda: ${encodeLevel(l)} ciao')!;
    expect(back.map, l.map);
    expect(back.ice, 4);
    expect(back.current, -1);
    expect(back.dark, isTrue);
    expect(back.boss, isTrue);
    expect(back.crabs, [(1, 1)]);
    expect(decodeLevel('SG1.nonvalido'), isNull);
  });
}
