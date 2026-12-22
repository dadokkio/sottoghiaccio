import 'dart:math';

import '../i18n.dart';
import 'game.dart';
import 'levels.dart';

enum Skill {
  calm('Tranquilla', 'Easy', 4600, .25),
  sharp('Sveglia', 'Sharp', 3200, .10),
  fierce('Spietata', 'Ruthless', 2100, 0);

  const Skill(this._it, this._en, this.think, this.slip);
  final String _it, _en;
  String get label => tr(_it, _en);

  /// Millisecondi per posare un pezzo.
  final double think;

  /// Probabilità di sbagliare posizione.
  final double slip;
}

/// Gioca una partita al posto di una persona, con le stesse regole.
class Bot {
  Bot(this.game, this.skill, {int? seed}) : _rnd = Random(seed);

  final Game game;
  final Skill skill;
  final Random _rnd;

  int _planned = -1;
  Piece? _goal;
  double _clock = 0;
  double _hand = 0;

  void tick(double ms) {
    final g = game;
    if (!g.playing) return;
    if (_planned != g.pieces) {
      _planned = g.pieces;
      _clock = 0;
      _hand = 0;
      _goal = _choose();
      _guide();
    }
    _clock += ms;
    _hand += ms;
    if (_hand >= 170) {
      _hand = 0;
      _nudge();
    }
    if (_clock >= skill.think) {
      for (var i = 0; i < 14 && _nudge(); i++) {}
      g.drop();
    }
  }

  /// Una mossa verso la posizione scelta. Falso quando è arrivato.
  bool _nudge() {
    final goal = _goal;
    if (goal == null) return false;
    final p = game.piece;
    if (p.turns != goal.turns) return game.rotate();
    if (p.x != goal.x) return game.shift((goal.x - p.x).sign);
    return false;
  }

  Piece? _choose() {
    final g = game;
    final options = <(double, Piece)>[];
    for (var r = 0; r < 4; r++) {
      for (var x = -2; x < cols; x++) {
        for (var dy = 0; dy <= 2; dy++) {
          final p = Piece(g.piece.kind, r, x, g.piece.y + dy);
          if (g.fits(p)) {
            options.add((_score(g.landing(p)), p));
            break;
          }
        }
      }
    }
    if (options.isEmpty) return null;
    options.sort((a, b) => b.$1.compareTo(a.$1));
    final slip = _rnd.nextDouble() < skill.slip;
    return options[slip ? min(options.length - 1, 1 + _rnd.nextInt(4)) : 0].$2;
  }

  double _score(Piece p) {
    final g = [for (final r in game.grid) List<int>.of(r)];
    for (final (x, y) in p.cells) {
      if (y < game.ice || y < 0) return -1e9;
      g[y][x] = Cell.rubble;
    }
    var n = 0;
    for (var y = 0; y < rows; y++) {
      if (g[y].every((t) => t != 0)) {
        n++;
        g.removeAt(y);
        g.insert(0, List<int>.filled(cols, 0));
      }
    }
    var holes = 0, cover = 0, bumps = 0, total = 0;
    int? before;
    for (var x = 0; x < cols; x++) {
      var top = 0;
      while (top < rows && g[top][x] == 0) {
        top++;
      }
      final h = rows - top;
      total += h;
      if (before != null) bumps += (h - before).abs();
      before = h;
      var above = 0;
      for (var y = top; y < rows; y++) {
        if (g[y][x] != 0) {
          above++;
        } else {
          holes++;
          cover += above;
        }
      }
    }
    return n * n * 6 + n * 4 - holes * 7 - cover * 1.5 - bumps * 1.5 - total * 1.2;
  }

  /// Chiama la palombara verso la cassa o il vetro più vicino.
  void _guide() {
    final g = game;
    if (g.diver.target >= 0 || g.signals == 0) return;
    int? column;
    var best = 9;
    for (var y = max(0, g.diver.y - 1); y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final t = g.grid[y][x];
        if (!Cell.crate(t) && t != Cell.glass && t != Cell.bomb) continue;
        final d = (x - g.diver.x).abs() + (y - g.diver.y).abs() * 2;
        if (d < best) {
          best = d;
          column = x;
        }
      }
    }
    final c = column;
    if (c != null && !g.path().any((d) => d.x == c)) g.signalCall(c);
  }
}
