import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sottoghiaccio/core/daily.dart';
import 'package:sottoghiaccio/core/ranking.dart';
import 'package:sottoghiaccio/store.dart';

DailyResult _r({bool won = true, int pieces = 30, int seconds = 90, double depth = 1}) =>
    DailyResult(won: won, pieces: pieces, crates: 0, seconds: seconds, depth: depth);

void main() {
  test('chi vince sta sopra chi perde, anche con tanti pezzi', () {
    expect(dailyScore(_r(pieces: 999, seconds: 5000)),
        greaterThan(dailyScore(_r(won: false, depth: 1))));
  });

  test('tra chi vince contano meno pezzi, poi meno tempo', () {
    expect(dailyScore(_r(pieces: 20, seconds: 300)),
        greaterThan(dailyScore(_r(pieces: 21, seconds: 10))));
    expect(dailyScore(_r(pieces: 20, seconds: 60)),
        greaterThan(dailyScore(_r(pieces: 20, seconds: 61))));
  });

  test('tra chi perde conta quanto è scesa', () {
    expect(dailyScore(_r(won: false, depth: .7)),
        greaterThan(dailyScore(_r(won: false, depth: .3))));
  });

  test('i punteggi stanno nei limiti delle regole del database', () {
    for (final r in [
      _r(pieces: 0, seconds: 0),
      _r(pieces: 5000, seconds: 99999),
      _r(won: false, depth: 0),
      _r(won: false, depth: 3),
    ]) {
      expect(dailyScore(r), inInclusiveRange(0, 2000000));
    }
  });

  test('righe rovinate scartate, nomi ripuliti', () {
    expect(RankEntry.parse('a', 'testo'), isNull);
    expect(RankEntry.parse('a', {'name': 'x'}), isNull);
    final e = RankEntry.parse('a', {
      'name': '  Una\n  palombara   molto lunga davvero ',
      'score': 12,
      'depth': 12,
    })!;
    expect(e.name, 'Una palombara mo');
    expect(e.score, 12);
  });

  test('ordine e posizione', () {
    final rows = ranked([
      const RankEntry(uid: 'a', name: 'A', score: 3),
      const RankEntry(uid: 'b', name: 'B', score: 9),
      const RankEntry(uid: 'c', name: 'C', score: 5),
    ]);
    expect(rows.map((e) => e.uid), ['b', 'c', 'a']);
    expect(placeOf(rows, 'a'), 3);
    expect(placeOf(rows, 'z'), isNull);
  });

  test('i giorni mandati alle classifiche si ricordano e si dimenticano', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'rankedDays': ['20261221']});
    await Store.load();
    expect(Store.rankedDays, {'20261221'});
    Store.addRankedDay('20261222');
    Store.addRankedDay('20261222');
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList('rankedDays')!.toSet(), {'20261221', '20261222'});
    Store.forgetRankedDays(['20261221']);
    expect(p.getStringList('rankedDays'), ['20261222']);
  });
}
