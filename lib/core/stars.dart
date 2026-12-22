import 'bot.dart';
import 'game.dart';
import 'levels.dart';

/// Le tre stelle di un livello: arrivare, il tesoro, la rapidità.
class Stars {
  const Stars(this.won, this.treasure, this.quick);
  final bool won, treasure, quick;

  int get mask => (won ? 1 : 0) | (treasure ? 2 : 0) | (quick ? 4 : 0);
  int get count => mask.toRadixString(2).replaceAll('0', '').length;

  static Stars of(Game g, int par) {
    final won = g.status == Status.win;
    final bool treasure;
    if (g.startCrates > 0) {
      treasure = g.cratesLost == 0 && g.crates >= g.startCrates;
    } else if (g.startGlass > 0) {
      treasure = g.glass >= g.startGlass;
    } else {
      treasure = g.cratesLost == 0;
    }
    return Stars(won, won && treasure, won && g.pieces <= par);
  }
}

int bits(int mask) => mask.toRadixString(2).replaceAll('0', '').length;

/// Cosa chiede la seconda stella in quel livello.
enum TreasureGoal { crates, glass, keep }

TreasureGoal treasureGoal(Level l) {
  final cells = [for (var i = 0; i < l.map.length; i++) ...l.row(i)];
  if (cells.any(Cell.crate)) return TreasureGoal.crates;
  if (cells.contains(Cell.glass)) return TreasureGoal.glass;
  return TreasureGoal.keep;
}

final Map<int, int> _pars = {};

/// Pezzi entro cui arrivare per la terza stella: l'IA migliore, con margine.
int parFor(int level) => _pars.putIfAbsent(level, () {
      final g = Game(level, seed: 1000 + level);
      final bot = Bot(g, Skill.fierce, seed: level);
      while (g.playing && g.pieces < 200) {
        bot.tick(20);
        g.tick(20);
      }
      return g.status == Status.win ? (g.pieces * 1.25).ceil() + 2 : 40;
    });
