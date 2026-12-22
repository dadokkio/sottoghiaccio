import 'package:flutter_test/flutter_test.dart';
import 'package:sottoghiaccio/core/game.dart';
import 'package:sottoghiaccio/online.dart';

void main() {
  test('lo stato di un campo viaggia e si ricompone', () {
    final a = Game(4, seed: 9)..drop();
    final b = Game(4, seed: 9);
    applyState(b, encodeState(a));
    expect(b.grid, a.grid);
    expect(b.diver.x, a.diver.x);
    expect(b.ice, a.ice);
    expect(b.piece.cells, a.piece.cells);
  });

  test('nessun livello della piovra nel versus', () {
    expect(versusLevels, isNotEmpty);
    expect(versusLevels.contains(9), isFalse);
  });
}
