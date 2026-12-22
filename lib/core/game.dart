import 'dart:math';

import '../i18n.dart';
import 'levels.dart';
import 'perks.dart';

const int cols = 8;
const int rows = 15;

/// Ossigeno ridato da 0..4 righe completate insieme.
const List<double> airForLines = [0, 5, 12, 22, 30];

class Shape {
  const Shape(this.size, this.cells);
  final int size;
  final List<(int, int)> cells;
}

/// Pezzi propri del gioco: da 2, 3 e 5 quadretti, nessuno dei sette classici.
const List<Shape> shapes = [
  Shape(2, [(0, 0), (1, 0)]), // sasso doppio
  Shape(3, [(0, 1), (1, 1), (2, 1)]), // trave
  Shape(2, [(0, 0), (0, 1), (1, 1)]), // gomito
  Shape(3, [(0, 0), (1, 0), (0, 1), (1, 1), (0, 2)]), // àncora
  Shape(3, [(0, 0), (2, 0), (0, 1), (1, 1), (2, 1)]), // ferro di cavallo
  Shape(3, [(0, 0), (0, 1), (0, 2), (1, 2), (2, 2)]), // squadra
  Shape(3, [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)]), // stella marina
];

/// Quello che si sa di un pezzo prima che cada: forma ed eventuale speciale.
class PieceKind {
  const PieceKind(this.shape, [this.special = 0, this.specialIndex = 0]);
  final int shape;
  final int special;
  final int specialIndex;

  int specialAt(int i) => special != 0 && i == specialIndex ? special : 0;
}

class Piece {
  const Piece(this.kind, this.turns, this.x, this.y);
  final PieceKind kind;
  final int turns;
  final int x;
  final int y;

  Piece moved({int dx = 0, int dy = 0, int turn = 0}) =>
      Piece(kind, (turns + turn) % 4, x + dx, y + dy);

  List<(int, int)> get cells {
    final s = shapes[kind.shape];
    return [
      for (final (cx, cy) in s.cells) _turned(cx, cy, s.size),
    ];
  }

  (int, int) _turned(int cx, int cy, int n) {
    var a = cx, b = cy;
    for (var i = 0; i < turns; i++) {
      final t = a;
      a = n - 1 - b;
      b = t;
    }
    return (a + x, b + y);
  }
}

enum Move { none, walk, climb, fall, rise, crack }

class Diver {
  const Diver({
    required this.x,
    required this.y,
    this.dir = 1,
    this.target = -1,
    this.wait = 0,
    this.stop = 0,
    this.rise = 0,
    this.drift = false,
    this.move = Move.none,
  });

  final int x;
  final int y;
  final int dir;

  /// Colonna verso cui è stata chiamata, -1 se nessuna.
  final int target;
  final double wait;
  final double stop;
  final int rise;
  final bool drift;
  final Move move;

  Diver copy({
    int? x,
    int? y,
    int? dir,
    int? target,
    double? wait,
    double? stop,
    int? rise,
    bool? drift,
    Move? move,
  }) =>
      Diver(
        x: x ?? this.x,
        y: y ?? this.y,
        dir: dir ?? this.dir,
        target: target ?? this.target,
        wait: wait ?? this.wait,
        stop: stop ?? this.stop,
        rise: rise ?? this.rise,
        drift: drift ?? this.drift,
        move: move ?? this.move,
      );
}

enum FxKind { lock, line, lost, glass, bubble, crate, ice, sos, attack, eel, boss }

class Fx {
  const Fx(this.kind,
      {this.text = '', this.rows = const [], this.y = 0, this.n = 0, this.x = -1});
  final FxKind kind;
  final int x;
  final String text;
  final List<int> rows;
  final int y;
  final int n;
}

enum Status { play, win, lose }

enum Kind { crab, jelly }

/// Granchio o medusa: si muovono da soli sul campo.
class Critter {
  Critter(this.kind, this.x, this.y, [this.dir = 1]);
  final Kind kind;
  int x, y, dir;
  double clock = 0;

  /// Da quanto la medusa è ferma.
  double still = 0;

  Critter copy() => Critter(kind, x, y, dir)
    ..clock = clock
    ..still = still;
}

enum Cause { none, ice, air, block }

/// Le regole del gioco. Nessuna dipendenza da Flutter: si prova con `dart test`.
class Game {
  Game(int levelIndex, {int? seed, int undos = 3})
      : this.custom(levels[levelIndex],
            levelIndex: levelIndex, seed: seed, undos: undos);

  Game.custom(this.level,
      {this.levelIndex = -1, int? seed, this.undos = 3, Perks? perks})
      : perks = perks ?? Perks(),
        _bagRnd = Random(seed),
        _coralRnd = Random(seed == null ? null : seed + 1) {
    final map = level.map;
    grid = [
      for (var y = 0; y < rows; y++)
        y < rows - map.length
            ? List<int>.filled(cols, 0)
            : level.row(y - rows + map.length),
    ];
    left = _iceEvery;
    signals = 4 + this.perks[Perk.signal];
    startCrates = grid.expand((r) => r).where(Cell.crate).length;
    final top = rows - level.map.length;
    for (final (x, y) in level.crabs) {
      critters.add(Critter(Kind.crab, x, y + top));
    }
    if (level.boss) {
      octopus = grid.expand((r) => r).where((t) => t == Cell.bomb).length;
    }
    startGlass = grid.expand((r) => r).where((t) => t == Cell.glass).length;
    var y = 0;
    while (y < rows - 1 && grid[y + 1][1] == 0) {
      y++;
    }
    diver = Diver(x: 1, y: y);
    _spawn(_pull());
  }

  final int levelIndex;
  final Level level;
  final Perks perks;
  final Random _bagRnd;
  final Random _coralRnd;

  late List<List<int>> grid;
  late Piece piece;
  late Diver diver;

  int ice = 0;
  late int left;
  double air = 100;
  int signals = 4;
  int undos;
  List<PieceKind> queue = [];
  PieceKind? held;
  bool holdUsed = false;

  Status status = Status.play;
  Cause cause = Cause.none;
  int pieces = 0;
  int lines = 0;
  int crates = 0;
  double time = 0;

  // Per stelle, statistiche e condivisione.
  int glass = 0;
  int cratesLost = 0;
  int combos = 0;
  int deepest = 0;
  late final int startCrates;

  final List<Critter> critters = [];

  /// Vita della piovra (casse esplosive ancora da far scoppiare).
  int octopus = 0;

  /// Riga che il tentacolo sta per colpire, -1 se nessuna.
  int tentacleRow = -1;
  double tentacleAt = 0;
  double _nextTentacle = 6000;
  double _nextJelly = 9000;
  double _nextEel = 8000;
  double _currentClock = 0;
  late final int startGlass;
  double _lastLineAt = -1e9;
  double _lastCrateAt = -1e9;

  /// Istante in cui è comparso il pezzo attuale.
  double spawnedAt = 0;

  /// Righe di ghiaccio da mandare all'avversario nel versus.
  int attack = 0;
  final List<Fx> fx = [];

  /// Il pezzo attuale non è potuto entrare e sta per sparire.
  bool broken = false;
  double _brokenWait = 0;

  double _walk = 0;
  double _fall = 0;
  double _rest = 0;
  int _lastSos = -9;
  _Saved? _current;
  _Saved? _previous;

  bool get playing => status == Status.play;
  bool get canUndo => undos > 0 && _previous != null;
  int get _iceEvery => level.ice + perks[Perk.slowIce];
  int get _maxSignals => 6 + perks[Perk.signal];
  bool get _bigCrates => perks[Perk.crates] > 0;

  // ---- pezzi ----

  void _fill() {
    while (queue.length < 4) {
      final bag = [for (var i = 0; i < shapes.length; i++) i]..shuffle(_bagRnd);
      for (final s in bag) {
        queue.add(_bagRnd.nextDouble() < .3
            ? PieceKind(
                s,
                level.falling[_bagRnd.nextInt(level.falling.length)],
                _bagRnd.nextInt(shapes[s].cells.length),
              )
            : PieceKind(s));
      }
    }
  }

  PieceKind _pull() {
    _fill();
    final k = queue.removeAt(0);
    _fill();
    return k;
  }

  void _spawn(PieceKind k) {
    final flat = Piece(k, 0, (cols - shapes[k.shape].size) ~/ 2, 0);
    final top = flat.cells.map((c) => c.$2).reduce(min);
    piece = flat.moved(dy: ice - top);
    _fall = 0;
    _rest = 0;
    spawnedAt = time;
    // Nessuno spazio per entrare: il pezzo si distrugge e conta come usato.
    broken = !fits(piece);
    if (broken) {
      _brokenWait = 450;
      fx.add(Fx(FxKind.lost,
          text: tr('Pezzo distrutto!', 'Piece destroyed!'), y: ice + 2));
      return;
    }
    _current = _Saved(this);
  }

  bool fits(Piece p) => p.cells.every((c) {
        final (x, y) = c;
        return x >= 0 &&
            x < cols &&
            y < rows &&
            (y < 0 || grid[y][x] == 0);
      });

  Critter? critterAt(int x, int y) {
    for (final c in critters) {
      if (c.x == x && c.y == y) return c;
    }
    return null;
  }

  bool _pieceAt(int x, int y) => piece.cells.any((c) => c.$1 == x && c.$2 == y);

  bool _freeFor(int x, int y) =>
      x >= 0 &&
      x < cols &&
      y >= ice &&
      y < rows &&
      grid[y][x] == 0 &&
      critterAt(x, y) == null &&
      !(diver.x == x && diver.y == y);

  bool _try(Piece p) {
    if (!playing || broken || !fits(p)) return false;
    piece = p;
    _rest = 0;
    return true;
  }

  bool shift(int dx) => _try(piece.moved(dx: dx));

  bool rotate() {
    // Se ruotato toccherebbe il ghiaccio o le macerie, prova a spostarlo un po'.
    for (final (dx, dy) in const [
      (0, 0), (1, 0), (-1, 0), (0, 1), (1, 1), (-1, 1), (0, -1), (2, 0), //
      (-2, 0), (0, 2),
    ]) {
      if (_try(piece.moved(dx: dx, dy: dy, turn: 1))) return true;
    }
    return false;
  }

  bool softDrop() {
    final p = piece.moved(dy: 1);
    if (!playing || broken || !fits(p)) return false;
    piece = p;
    _fall = 0;
    return true;
  }

  Piece landing([Piece? from]) {
    var p = from ?? piece;
    while (fits(p.moved(dy: 1))) {
      p = p.moved(dy: 1);
    }
    return p;
  }

  void drop() {
    if (!playing || broken) return;
    piece = landing();
    _lock();
  }

  bool hold() {
    if (!playing || holdUsed || broken) return false;
    final old = held;
    held = piece.kind;
    _spawn(old ?? _pull());
    holdUsed = true;
    return true;
  }

  // ---- segnali ----

  bool signalStop() {
    if (!playing || signals < 1) return false;
    signals--;
    diver = diver.copy(stop: 5000, target: -1, wait: 0);
    return true;
  }

  bool signalCall([int? column]) {
    if (!playing || signals < 1) return false;
    signals--;
    final xs = piece.cells.map((c) => c.$1);
    final c = column ?? ((xs.reduce(min) + xs.reduce(max)) / 2).round();
    diver = diver.copy(target: c, wait: 7000, stop: 0);
    return true;
  }

  // ---- palombara ----

  /// Un passo. La stessa funzione muove lei e calcola l'anteprima.
  Diver step(Diver start, List<List<int>> g, int iceRow) {
    bool blocked(int x, int y) =>
        x < 0 ||
        x >= cols ||
        y >= rows ||
        y < iceRow ||
        Cell.solid(g[y][x]) ||
        critterAt(x, y) != null;
    var d = start;
    final x = d.x, y = d.y;
    if (d.rise > 0 && !blocked(x, y - 1)) {
      return d.copy(y: y - 1, rise: d.rise - 1, move: Move.rise);
    }
    if (d.drift) {
      d = d.copy(rise: 0, drift: false);
      for (final dir in [d.dir, -d.dir]) {
        if (!blocked(x + dir, y)) {
          return d.copy(x: x + dir, dir: dir, move: Move.walk);
        }
      }
    }
    if (y + 1 < rows && g[y + 1][x] == Cell.glass) {
      return d.copy(y: y + 1, move: Move.crack);
    }
    if (!blocked(x, y + 1)) return d.copy(y: y + 1, move: Move.fall);
    if (d.stop > 0 || d.target == x) return d.copy(move: Move.none);

    Diver? go(int dir) {
      if (!blocked(x + dir, y)) {
        return d.copy(x: x + dir, dir: dir, move: Move.walk);
      }
      if (!blocked(x, y - 1) && !blocked(x + dir, y - 1)) {
        return d.copy(x: x + dir, y: y - 1, dir: dir, move: Move.climb);
      }
      return null;
    }

    if (d.target >= 0) {
      final dir = (d.target - x).sign;
      return go(dir) ?? d.copy(dir: dir, move: Move.none);
    }
    return go(d.dir) ?? go(-d.dir) ?? d.copy(move: Move.none);
  }

  /// Effetto della casella in cui entra. Restituisce anche il ghiaccio nuovo.
  (Diver, int) _touch(Diver d, List<List<int>> g, int iceRow) {
    final t = g[d.y][d.x];
    if (t == Cell.empty) return (d, iceRow);
    g[d.y][d.x] = Cell.empty;
    if (t == Cell.bubble) return (d.copy(rise: 3, drift: true), iceRow);
    if (t == Cell.glass && perks[Perk.chain] > 0) {
      for (final dir in const [-1, 1]) {
        for (var x = d.x + dir; x >= 0 && x < cols && g[d.y][x] == Cell.glass; x += dir) {
          g[d.y][x] = Cell.empty;
        }
      }
    }
    if (t == Cell.pick) {
      for (var y = d.y + 1; y <= d.y + (_bigCrates ? 4 : 2) && y < rows; y++) {
        if (g[y][d.x] == Cell.bomb) break; // il piccone non tocca le casse esplosive
        g[y][d.x] = Cell.empty;
      }
    }
    if (t == Cell.heat) return (d, max(0, iceRow - (_bigCrates ? 4 : 2)));
    return (d, iceRow);
  }

  void _enter(Diver d) {
    final t = grid[d.y][d.x];
    final (next, iceRow) = _touch(d, grid, ice);
    diver = next;
    ice = iceRow;
    deepest = max(deepest, diver.y);
    if (Cell.crate(t)) {
      crates++;
      signals = min(_maxSignals, signals + 1);
      _lastCrateAt = time;
      if (time - _lastLineAt < 2500) _combo();
    }
    switch (t) {
      case Cell.glass:
        glass++;
        fx.add(const Fx(FxKind.glass));
      case Cell.bubble:
        fx.add(Fx(FxKind.bubble, text: tr('Su!', 'Up!'), y: d.y));
      case Cell.pick:
        fx.add(Fx(FxKind.crate, text: tr('Piccone!', 'Pickaxe!'), y: d.y));
      case Cell.air:
        air = min(100.0, air + (_bigCrates ? 60 : 30));
        fx.add(Fx(FxKind.crate, text: _bigCrates ? tr('+60 ossigeno', '+60 oxygen') : tr('+30 ossigeno', '+30 oxygen'), y: d.y));
      case Cell.heat:
        fx.add(Fx(FxKind.crate, text: tr('Ghiaccio su!', 'Ice up!'), y: d.y));
      case Cell.bomb:
        if (octopus > 0) octopus--;
        fx.add(Fx(FxKind.boss,
            text: octopus > 0
                ? tr('Colpita! Ne mancano $octopus', 'Hit! $octopus to go')
                : tr('Piovra sconfitta!', 'Octopus defeated!'),
            y: d.y));
        if (octopus == 0 && level.boss) status = Status.win;
    }
  }

  /// I prossimi passi, per i pallini gialli.
  List<Diver> path([int n = 6]) {
    final g = [for (final r in grid) List<int>.of(r)];
    final out = <Diver>[];
    var d = diver;
    var iceRow = ice;
    for (var i = 0; i < n; i++) {
      d = step(d, g, iceRow);
      if (d.move == Move.none) break;
      (d, iceRow) = _touch(d, g, iceRow);
      out.add(d);
      if (d.y == rows - 1) break;
    }
    return out;
  }

  // ---- posa ----

  void _growCoral() {
    final free = <(int, int)>[];
    var n = 0;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        if (grid[y][x] != Cell.coral) continue;
        n++;
        for (final (dx, dy) in const [(0, -1), (1, 0), (-1, 0), (0, 1)]) {
          final u = x + dx, v = y + dy;
          if (u >= 0 &&
              u < cols &&
              v > ice + 3 &&
              v < rows &&
              grid[v][u] == 0 &&
              !(u == diver.x && v == diver.y)) {
            free.add((u, v));
          }
        }
      }
    }
    if (n > 0 && n < 8 && free.isNotEmpty) {
      final (x, y) = free[_coralRnd.nextInt(free.length)];
      grid[y][x] = Cell.coral;
    }
  }

  void _lock() {
    _previous = _current;
    pieces++;
    holdUsed = false;
    fx.add(const Fx(FxKind.lock));
    final cells = piece.cells;
    // Quello che sporge nel ghiaccio viene tagliato via.
    if (cells.any((c) => c.$2 < ice)) {
      fx.add(Fx(FxKind.ice, text: tr('Tagliato!', 'Cut!'), y: ice + 1));
    }
    for (final (x, y) in cells) {
      final c = critterAt(x, y);
      if (c != null) {
        critters.remove(c);
        fx.add(Fx(FxKind.lost,
            text: c.kind == Kind.crab
                ? tr('Granchio schiacciato', 'Crab squashed')
                : tr('Medusa scoppiata', 'Jellyfish popped'),
            y: y));
      }
    }
    for (var i = 0; i < cells.length; i++) {
      final (x, y) = cells[i];
      if (y >= ice && y >= 0) {
        final s = piece.kind.specialAt(i);
        grid[y][x] = s == 0 ? Cell.rubble : s;
      }
    }
    // Un pezzo posato su di lei non la schiaccia: la fa salire.
    var dy = diver.y;
    while (dy >= 0 && grid[dy][diver.x] != 0) {
      dy--;
    }
    if (dy < ice) {
      diver = diver.copy(y: max(0, dy));
      _lose(Cause.ice);
      return;
    }
    diver = diver.copy(y: dy);
    if (pieces % 4 == 0) _growCoral();

    final full = [
      for (var y = 0; y < rows; y++)
        if (grid[y].every((t) => t != 0)) y,
    ];
    final n = full.length;
    if (n > 0) {
      final lostHere = [
        for (final y in full) ...grid[y].where(Cell.crate),
      ].length;
      final lost = lostHere > 0;
      cratesLost += lostHere;
      final bombs = [
        for (final y in full) ...grid[y].where((t) => t == Cell.bomb),
      ].length;
      for (final y in full) {
        grid.removeAt(y);
        grid.insert(0, List<int>.filled(cols, 0));
      }
      for (final c in critters) {
        c.y += full.where((y) => y > c.y).length;
      }
      // Una cassa esplosiva in una riga completata scoppia anche lei.
      if (bombs > 0 && level.boss && octopus > 0) {
        octopus = max(0, octopus - bombs);
        fx.add(Fx(FxKind.boss,
            text: octopus > 0
                ? tr('Colpita! Ne mancano $octopus', 'Hit! $octopus to go')
                : tr('Piovra sconfitta!', 'Octopus defeated!'),
            y: full.first));
        if (octopus == 0) status = Status.win;
      }
      diver = diver.copy(y: diver.y + full.where((y) => y > diver.y).length);
      lines += n;
      _lastLineAt = time;
      if (time - _lastCrateAt < 2500) _combo();
      final gain = airForLines[n] * (1 + .5 * perks[Perk.lungs]);
      air = min(100.0, air + gain);
      fx.add(Fx(
        lost ? FxKind.lost : FxKind.line,
        text: lost ? tr('Cassa persa!', 'Crate lost!') : tr('+${gain.round()} ossigeno', '+${gain.round()} oxygen'),
        rows: full,
        y: full.first,
        n: n,
      ));
    }
    if (n > 1) {
      ice = max(0, ice - 1);
      signals = min(_maxSignals, signals + 1);
      left = _iceEvery;
      attack += const [0, 0, 1, 2, 4][n];
    } else if (--left <= 0) {
      left = _iceEvery;
      _lowerIce(1);
    }
    _check();
    if (!playing) return;
    _maybeSendAir();
    _spawn(_pull());
  }

  /// Fine di un pezzo distrutto: conta come posato, senza lasciare nulla.
  void _discard() {
    broken = false;
    pieces++;
    holdUsed = false;
    if (--left <= 0) {
      left = _iceEvery;
      _lowerIce(1);
    }
    _check();
    if (!playing) return;
    _maybeSendAir();
    _spawn(_pull());
  }

  /// Cassa aperta e riga fatta a poca distanza: un premio.
  void _combo() {
    _lastLineAt = _lastCrateAt = -1e9;
    combos++;
    signals = min(_maxSignals, signals + 1);
    air = min(100.0, air + 10);
    fx.add(Fx(FxKind.crate,
        text: tr('Combo! +1 segnale', 'Combo! +1 signal'), y: diver.y - 1));
  }

  void _moveBombDown() {
    final spots = [
      for (var y = max(ice + 2, diver.y); y < rows; y++)
        for (var x = 0; x < cols; x++)
          if (grid[y][x] == Cell.rubble || grid[y][x] == Cell.rock) (x, y),
    ];
    if (spots.isEmpty) return;
    final (x, y) = spots[_coralRnd.nextInt(spots.length)];
    grid[y][x] = Cell.bomb;
  }

  void _lowerIce(int by) {
    final crushed = [
      for (var y = ice; y < min(rows, ice + by); y++)
        ...grid[y].where((t) => t == Cell.bomb),
    ].length;
    ice = min(rows, ice + by);
    critters.removeWhere((c) => c.y < ice);
    // Le casse esplosive non si perdono: ne ricompare una più in basso.
    for (var i = 0; i < crushed; i++) {
      _moveBombDown();
    }
    for (var y = 0; y < ice; y++) {
      grid[y].fillRange(0, cols, 0);
    }
    fx.add(const Fx(FxKind.ice));
  }

  /// Attacco ricevuto nel versus: righe di roccia dal fondo, con un buco
  /// nella stessa colonna. Spingono in su tutto, palombara compresa.
  void receiveRows(int n) {
    if (!playing || n <= 0) return;
    final gap = _coralRnd.nextInt(cols);
    for (var i = 0; i < n; i++) {
      grid.removeAt(0);
      grid.add([for (var x = 0; x < cols; x++) x == gap ? 0 : Cell.rock]);
    }
    // Quello che sale dentro il ghiaccio viene frantumato.
    for (var y = 0; y < ice; y++) {
      grid[y].fillRange(0, cols, 0);
    }
    diver = diver.copy(y: diver.y - n);
    for (final c in critters) {
      c.y -= n;
    }
    critters.removeWhere((c) => c.y < ice);
    fx.add(Fx(FxKind.attack,
        text: n == 1 ? tr('Riga nemica!', 'Enemy row!') : tr('$n righe nemiche!', '$n enemy rows!'), y: rows - 3));
    _check();
    if (!playing) return;
    if (fits(piece)) return;
    for (var k = 1; k <= n; k++) {
      if (fits(piece.moved(dy: -k))) {
        piece = piece.moved(dy: -k);
        return;
      }
    }
    // Non c'è più posto: il pezzo si distrugge.
    broken = true;
    _brokenWait = 450;
  }

  /// Poco ossigeno e nessuna cassa d'aria sul campo: ne arriva una.
  void _maybeSendAir() {
    if (air >= 40 || pieces - _lastSos < 6) return;
    if (grid.any((r) => r.contains(Cell.air))) return;
    if (queue.take(2).any((k) => k.special == Cell.air)) return;
    final s = queue.first.shape;
    queue[0] =
        PieceKind(s, Cell.air, _coralRnd.nextInt(shapes[s].cells.length));
    _lastSos = pieces;
    fx.add(Fx(FxKind.sos, text: tr('Aria in arrivo!', 'Air incoming!'), y: 7));
  }

  void _lose(Cause c) {
    if (!playing) return;
    status = Status.lose;
    cause = c;
  }

  void _check() {
    if (!playing) return;
    if (diver.y < ice) {
      _lose(Cause.ice);
    } else if (diver.y == rows - 1 && !level.boss) {
      status = Status.win;
    }
  }

  // ---- tempo ----

  void tick(double ms) {
    if (!playing) return;
    time += ms;
    air -= ms / 10 / level.air * pow(.8, perks[Perk.tank]);
    if (air <= 0) {
      air = 0;
      _lose(Cause.air);
      return;
    }
    if (diver.stop > 0) diver = diver.copy(stop: max(0.0, diver.stop - ms));
    if (diver.wait > 0) {
      final w = diver.wait - ms;
      diver = w <= 0 ? diver.copy(wait: 0, target: -1) : diver.copy(wait: w);
    }
    _walk += ms;
    final next = step(diver, grid, ice);
    final pace = switch (next.move) {
      Move.fall => 130,
      Move.rise => 170,
      Move.crack => 420,
      _ => 560,
    };
    if (_walk >= pace) {
      _walk = 0;
      _enter(next);
      _check();
      if (!playing) return;
    }
    _world(ms);
    if (!playing) return;
    if (broken) {
      _brokenWait -= ms;
      if (_brokenWait <= 0) _discard();
      return;
    }
    if (fits(piece.moved(dy: 1))) {
      _fall += ms;
      if (_fall >= level.gravity) softDrop();
    } else {
      _rest += ms;
      if (_rest >= 550) _lock();
    }
  }

  /// Granchi, meduse, anguilla, corrente e piovra.
  void _world(double ms) {
    // Un pezzo che tocca una medusa la fa scoppiare.
    if (!broken) {
      for (final c in critters.where((c) => c.kind == Kind.jelly).toList()) {
        if (_pieceAt(c.x, c.y)) {
          critters.remove(c);
          fx.add(Fx(FxKind.lost,
              text: tr('Medusa scoppiata', 'Jellyfish popped'), y: c.y));
        }
      }
    }
    for (final c in List.of(critters)) {
      c.clock += ms;
      if (c.kind == Kind.crab) {
        if (c.clock < 800) continue;
        c.clock = 0;
        if (_freeFor(c.x, c.y + 1) && !_pieceAt(c.x, c.y + 1)) {
          c.y++;
          continue;
        }
        final nx = c.x + c.dir;
        if (diver.x == nx && diver.y == c.y) {
          // La spinge di una casella, se c'è posto.
          final px = nx + c.dir;
          if (px >= 0 &&
              px < cols &&
              !Cell.solid(grid[c.y][px]) &&
              critterAt(px, c.y) == null) {
            diver = diver.copy(x: px);
            fx.add(Fx(FxKind.attack, text: tr('Spinta!', 'Pushed!'), y: c.y));
          } else {
            c.dir = -c.dir;
          }
        } else if (_freeFor(nx, c.y) && !_pieceAt(nx, c.y)) {
          c.x = nx;
        } else {
          c.dir = -c.dir;
        }
      } else {
        if (c.clock < 900) continue;
        c.clock = 0;
        if (diver.x == c.x && diver.y == c.y + 1) {
          diver = diver.copy(stop: 2500, target: -1);
          critters.remove(c);
          fx.add(Fx(FxKind.attack,
              text: tr('Punta dalla medusa!', 'Jellyfish sting!'), y: c.y + 1));
        } else if (_freeFor(c.x, c.y + 1) && !_pieceAt(c.x, c.y + 1)) {
          c.y++;
          c.still = 0;
        } else if ((c.still += 900) >= 7000) {
          critters.remove(c);
        }
      }
    }
    if (level.jelly && (_nextJelly -= ms) <= 0) {
      _nextJelly = 14000;
      final free = [
        for (var x = 0; x < cols; x++)
          if (_freeFor(x, ice + 1) && !_pieceAt(x, ice + 1)) x,
      ];
      if (free.isNotEmpty &&
          critters.where((c) => c.kind == Kind.jelly).length < 2) {
        critters.add(
            Critter(Kind.jelly, free[_coralRnd.nextInt(free.length)], ice + 1));
      }
    }
    if (level.eel && (_nextEel -= ms) <= 0) {
      _nextEel = 9000;
      final food = [
        for (var y = ice + 2; y < rows; y++)
          for (var x = 0; x < cols; x++)
            if (grid[y][x] == Cell.rubble || grid[y][x] == Cell.rock) (x, y),
      ];
      if (food.isNotEmpty) {
        final (x, y) = food[_coralRnd.nextInt(food.length)];
        grid[y][x] = Cell.empty;
        fx.add(Fx(FxKind.eel, text: tr('Anguilla!', 'Eel!'), y: y, x: x));
      }
    }
    if (level.current != 0 && (_currentClock += ms) >= 2000) {
      _currentClock = 0;
      final p = piece.moved(dx: level.current);
      if (!broken && fits(p)) piece = p;
    }
    if (level.boss && octopus > 0) {
      if (tentacleRow < 0 && (_nextTentacle -= ms) <= 0) {
        _nextTentacle = 9000;
        // Colpisce solo righe dove ci sono già macerie.
        final targets = [
          for (var y = ice + 2; y < rows - 1; y++)
            if (grid[y].any((t) => t != 0)) y,
        ];
        if (targets.isNotEmpty) {
          tentacleRow = targets[_coralRnd.nextInt(targets.length)];
          tentacleAt = time;
        }
      } else if (tentacleRow >= 0 && time - tentacleAt >= 1300) {
        final r = tentacleRow;
        tentacleRow = -1;
        for (var x = cols - 1; x >= cols - 2; x--) {
          // Niente blocchi sospesi: riempie solo dove c'è un appoggio sotto.
          final held = r + 1 >= rows || grid[r + 1][x] != 0;
          if (held &&
              grid[r][x] == 0 &&
              !_pieceAt(x, r) &&
              critterAt(x, r) == null) {
            if (diver.x == x && diver.y == r) {
              diver = diver.copy(stop: 1500);
              continue;
            }
            grid[r][x] = Cell.rubble;
          }
        }
        fx.add(Fx(FxKind.attack,
            text: tr('Tentacolo!', 'Tentacle!'), y: r));
      }
    }
  }

  /// Riporta in cima l'ultimo pezzo posato.
  bool undo() {
    final s = _previous;
    if (s == null || undos < 1) return false;
    s.restore(this);
    undos--;
    _previous = null;
    _current = s;
    return true;
  }
}

/// Copia dello stato all'arrivo di un pezzo.
class _Saved {
  _Saved(Game g)
      : grid = [for (final r in g.grid) List<int>.of(r)],
        piece = g.piece,
        diver = g.diver,
        ice = g.ice,
        left = g.left,
        air = g.air,
        signals = g.signals,
        queue = List.of(g.queue),
        held = g.held,
        pieces = g.pieces,
        lines = g.lines,
        crates = g.crates,
        glass = g.glass,
        cratesLost = g.cratesLost,
        combos = g.combos,
        critters = [for (final c in g.critters) c.copy()],
        octopus = g.octopus,
        time = g.time,
        lastSos = g._lastSos;

  final List<List<int>> grid;
  final Piece piece;
  final Diver diver;
  final int ice, left, signals, pieces, lines, crates, lastSos;
  final int glass, cratesLost, combos, octopus;
  final List<Critter> critters;
  final double air, time;
  final List<PieceKind> queue;
  final PieceKind? held;

  void restore(Game g) {
    g.grid = [for (final r in grid) List<int>.of(r)];
    g.piece = piece;
    g.diver = diver;
    g.ice = ice;
    g.left = left;
    g.air = air;
    g.signals = signals;
    g.queue = List.of(queue);
    g.held = held;
    g.holdUsed = false;
    g.broken = false;
    g.pieces = pieces;
    g.lines = lines;
    g.crates = crates;
    g.glass = glass;
    g.cratesLost = cratesLost;
    g.combos = combos;
    g.octopus = octopus;
    g.tentacleRow = -1;
    g.critters
      ..clear()
      ..addAll([for (final c in critters) c.copy()]);
    g.time = time;
    g.spawnedAt = time;
    g._lastSos = lastSos;
    g._walk = 0;
    g._fall = 0;
    g._rest = 0;
    g.status = Status.play;
    g.cause = Cause.none;
    g.fx.clear();
  }
}
