/// Tipi di casella. 0 è acqua libera.
abstract final class Cell {
  static const empty = 0;
  static const rock = 1;
  static const rubble = 2;
  static const glass = 3;
  static const air = 4;
  static const coral = 5;
  static const bubble = 6;
  static const heat = 7;
  static const pick = 8;

  /// Ferma la palombara (casse e bolle no: ci entra).
  static bool solid(int t) =>
      t == rock || t == rubble || t == glass || t == coral;
  static bool crate(int t) => t == air || t == heat || t == pick;
}

const Map<String, int> _chars = {
  '#': Cell.rock,
  'v': Cell.glass,
  'a': Cell.air,
  'c': Cell.coral,
  'b': Cell.bubble,
  'i': Cell.heat,
  'p': Cell.pick,
};

class Level {
  const Level({
    required this.ice,
    required this.air,
    required this.gravity,
    required this.falling,
    required this.map,
    this.intro,
  });

  /// Pezzi posati per ogni discesa del ghiaccio.
  final int ice;

  /// Secondi di ossigeno con la bombola piena.
  final double air;

  /// Millisecondi per ogni riga di caduta.
  final double gravity;

  /// Speciali che possono capitare dentro i pezzi.
  final List<int> falling;

  /// Righe dall'alto in basso.
  final List<String> map;

  /// Speciale nuovo da presentare all'inizio del livello.
  final int? intro;

  List<int> row(int i) => [for (final ch in map[i].split('')) _chars[ch] ?? 0];
}

const List<Level> levels = [
  Level(
    ice: 6,
    air: 75,
    gravity: 1000,
    falling: [3],
    intro: 3,
    map: [
      '###..###',
      '##v##..#',
      '.#######',
    ],
  ),
  Level(
    ice: 6,
    air: 70,
    gravity: 950,
    falling: [3, 4],
    intro: 4,
    map: [
      '##..a.##',
      '#####..#',
      '#.##v###',
    ],
  ),
  Level(
    ice: 6,
    air: 68,
    gravity: 900,
    falling: [3, 4],
    intro: 7,
    map: [
      '#.i....#',
      '###..###',
      '##v####.',
      '##.#####',
    ],
  ),
  Level(
    ice: 5,
    air: 76,
    gravity: 850,
    falling: [3, 4],
    intro: 8,
    map: [
      '##p#....',
      '####..##',
      '.####v##',
      '###.####',
    ],
  ),
  Level(
    ice: 5,
    air: 64,
    gravity: 800,
    falling: [3, 4, 6],
    intro: 6,
    map: [
      '#b.##..#',
      '##v##.##',
      '###a###.',
      '###.##v#',
    ],
  ),
  Level(
    ice: 5,
    air: 76,
    gravity: 750,
    falling: [3, 4, 6],
    intro: 5,
    map: [
      '...##...',
      '##c##.p#',
      '#.##va##',
      '#####..#',
      '###.####',
    ],
  ),
  Level(
    ice: 5,
    air: 76,
    gravity: 700,
    falling: [3, 4, 6],
    map: [
      '#..a...#',
      '##.##c##',
      '##v##..#',
      '#.###i##',
      '######.#',
    ],
  ),
  Level(
    ice: 4,
    air: 74,
    gravity: 650,
    falling: [3, 4, 6],
    map: [
      '##......',
      '#v##.b##',
      '#.##a###',
      '#p##.c##',
      '####v##.',
      '##.#####',
    ],
  ),
  Level(
    ice: 4,
    air: 72,
    gravity: 600,
    falling: [3, 4, 6, 7],
    map: [
      '...##...',
      '#a.##.i#',
      '###.#pc#',
      '####v#.#',
      '#.##v###',
      '####.###',
    ],
  ),
  Level(
    ice: 4,
    air: 70,
    gravity: 550,
    falling: [3, 4, 6, 8],
    map: [
      '##....##',
      '##p..b##',
      '#c.###i#',
      '##v##.##',
      '##.##c##',
      '####v##.',
    ],
  ),
  // ---- Dal livello 11: tutti gli speciali insieme ----
  Level(
    ice: 5,
    air: 74,
    gravity: 520,
    falling: [3, 4, 6, 7],
    map: [
      '##......',
      '#v##.a##',
      '#.####c#',
      '###v##.#',
      '##b##..#',
      '####.###',
    ],
  ),
  Level(
    ice: 5,
    air: 72,
    gravity: 510,
    falling: [3, 4, 6, 8],
    map: [
      '#....###',
      '##.v####',
      '#a##.###',
      '##v###.#',
      '#.####v#',
      '###.####',
    ],
  ),
  Level(
    ice: 5,
    air: 74,
    gravity: 500,
    falling: [3, 4, 6, 7],
    map: [
      '...##...',
      '#i.##.a#',
      '##c.#v##',
      '#.##.###',
      '###v###.',
      '##.#####',
    ],
  ),
  Level(
    ice: 4,
    air: 70,
    gravity: 490,
    falling: [3, 4, 6, 8],
    map: [
      '#.......',
      '##vvv.##',
      '#a####.#',
      '###p.#c#',
      '#.######',
      '####v#.#',
    ],
  ),
  Level(
    ice: 5,
    air: 74,
    gravity: 480,
    falling: [3, 4, 6, 7, 8],
    map: [
      '##.....#',
      '#b##.###',
      '####a#.#',
      '#.#v####',
      '##c##.v#',
      '###.####',
      '#v####.#',
    ],
  ),
  Level(
    ice: 4,
    air: 68,
    gravity: 470,
    falling: [3, 4, 6, 7, 8],
    map: [
      '#......#',
      '##.ii.##',
      '#c##.#c#',
      '##v..v##',
      '#.####.#',
      '#.#aa###',
    ],
  ),
  Level(
    ice: 4,
    air: 68,
    gravity: 460,
    falling: [3, 4, 6, 7, 8],
    map: [
      '##....##',
      '#p.##.b#',
      '###v.###',
      '#.##a#.#',
      '##c.##v#',
      '#v###.##',
      '####.###',
    ],
  ),
  Level(
    ice: 4,
    air: 72,
    gravity: 450,
    falling: [3, 4, 6, 7, 8],
    map: [
      '#.......',
      '#a#.####',
      '###v.c##',
      '#.##.###',
      '##p#.#v#',
      '#v###.##',
      '###.####',
    ],
  ),
  Level(
    ice: 4,
    air: 70,
    gravity: 430,
    falling: [3, 4, 6, 7, 8],
    map: [
      '...##...',
      '##.##.i#',
      '#bc.#c##',
      '#v.##.v#',
      '#.#aa###',
      '#.####.#',
      '##v.#v##',
    ],
  ),
  Level(
    ice: 3,
    air: 62,
    gravity: 410,
    falling: [3, 4, 6, 7, 8],
    map: [
      '##.....#',
      '#vvv.p##',
      '#a###.c#',
      '##.v####',
      '#c##b#.#',
      '###.##v#',
      '#.####a#',
    ],
  ),
];
