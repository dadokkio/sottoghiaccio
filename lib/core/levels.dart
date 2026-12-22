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

  /// Cassa esplosiva: colpisce la piovra.
  static const bomb = 9;

  // Non sono caselle: servono a presentare creature e fenomeni.
  static const crab = 20;
  static const jelly = 21;
  static const eel = 22;
  static const current = 23;
  static const dark = 24;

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
  'x': Cell.bomb,
};

class Level {
  const Level({
    required this.ice,
    required this.air,
    required this.gravity,
    required this.falling,
    required this.map,
    this.intro,
    this.current = 0,
    this.dark = false,
    this.jelly = false,
    this.eel = false,
    this.boss = false,
  });

  /// Corrente: -1 verso sinistra, 1 verso destra, 0 nessuna.
  final int current;

  /// Si vede solo intorno alla lampada.
  final bool dark;

  /// Ogni tanto scende una medusa.
  final bool jelly;

  /// Ogni tanto un'anguilla mangia un blocco.
  final bool eel;

  /// Livello della piovra: si vince colpendola con le casse esplosive.
  final bool boss;

  /// Granchi di partenza: la `k` nella mappa.
  List<(int, int)> get crabs => [
        for (var y = 0; y < map.length; y++)
          for (var x = 0; x < map[y].length; x++)
            if (map[y][x] == 'k') (x, y),
      ];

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
    air: 90,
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
    air: 84,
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
    air: 82,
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
    air: 91,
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
    air: 77,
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
    air: 91,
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
    air: 91,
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
    air: 89,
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
    air: 86,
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
    ice: 7,
    air: 102,
    gravity: 600,
    falling: [3, 4, 6, 8],
    map: [
      '##....##',
      '##p.xb.#',
      '#..###i#',
      '##v#x.##',
      '##.##.##',
      '#x##v##.',
    ],
    boss: true,
    intro: Cell.bomb,
  ),
  // ---- Dal livello 11: tutti gli speciali insieme ----
  Level(
    ice: 5,
    air: 89,
    gravity: 520,
    falling: [3, 4, 6, 7],
    map: [
      '##......',
      '#v#k.a##',
      '#.####c#',
      '###v##.#',
      '##b##..#',
      '####.###',
    ],
    intro: Cell.crab,
  ),
  Level(
    ice: 5,
    air: 86,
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
    current: 1,
    intro: Cell.current,
  ),
  Level(
    ice: 5,
    air: 89,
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
    jelly: true,
    intro: Cell.jelly,
  ),
  Level(
    ice: 4,
    air: 84,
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
    dark: true,
    intro: Cell.dark,
  ),
  Level(
    ice: 5,
    air: 96,
    gravity: 560,
    falling: [3, 4, 6, 7, 8],
    map: [
      '##.....#',
      '#b##.###',
      '##.#a#.#',
      '#.#v##.#',
      '##c#..v#',
      '###.####',
    ],
    eel: true,
    intro: Cell.eel,
  ),
  Level(
    ice: 4,
    air: 82,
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
    current: -1,
    jelly: true,
  ),
  Level(
    ice: 5,
    air: 91,
    gravity: 460,
    falling: [3, 4, 6, 7, 8],
    map: [
      '##....##',
      '#p.##.b#',
      '###v.###',
      '#.##a#.#',
      '##c#..v#',
      '#v.#.###',
    ],
    dark: true,
    eel: true,
  ),
  Level(
    ice: 4,
    air: 86,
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
    jelly: true,
    eel: true,
  ),
  Level(
    ice: 5,
    air: 86,
    gravity: 520,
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
    current: 1,
    dark: true,
  ),
  Level(
    ice: 4,
    air: 82,
    gravity: 410,
    falling: [3, 4, 6, 7, 8],
    map: [
      '##.....#',
      '#vvx.p##',
      '#a###.c#',
      '##.v####',
      '#c#xb#.#',
      '###.##v#',
      '#.##x#a#',
    ],
    boss: true,
    eel: true,
  ),
];
