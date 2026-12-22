import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core/game.dart';
import '../core/level_code.dart';
import '../core/levels.dart';
import '../i18n.dart';
import '../store.dart';
import 'art.dart';
import 'game_screen.dart';
import 'style.dart';

const _tile = {
  '.': Cell.empty,
  '#': Cell.rock,
  'v': Cell.glass,
  'a': Cell.air,
  'i': Cell.heat,
  'p': Cell.pick,
  'b': Cell.bubble,
  'c': Cell.coral,
  'x': Cell.bomb,
  'k': Cell.crab,
};

/// I livelli fatti con l'editor.
class MyLevelsScreen extends StatefulWidget {
  const MyLevelsScreen({super.key});

  @override
  State<MyLevelsScreen> createState() => _MyLevelsScreenState();
}

class _MyLevelsScreenState extends State<MyLevelsScreen> {
  Future<void> _edit([int? index]) async {
    final code = index == null ? null : Store.myLevels[index].$2;
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => EditorScreen(index: index, code: code)));
    if (mounted) setState(() {});
  }

  Future<void> _import() async {
    final box = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('Importa un livello', 'Import a level')),
        content: TextField(
          controller: box,
          autofocus: true,
          decoration: InputDecoration(
              hintText: tr('Incolla qui il codice SG1…', 'Paste the SG1… code here')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(tr('Annulla', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(c, box.text),
              child: Text(tr('Importa', 'Import'))),
        ],
      ),
    );
    if (code == null || !mounted) return;
    final level = decodeLevel(code);
    if (level == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Questo codice non è un livello valido.',
              'This code is not a valid level.'))));
      return;
    }
    setState(() {
      Store.myLevels.add((tr('Importato ${Store.myLevels.length + 1}',
          'Imported ${Store.myLevels.length + 1}'), encodeLevel(level)));
      Store.saveMyLevels();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(tr('I tuoi livelli', 'Your levels')),
            backgroundColor: Tint.sea),
        body: SeaBackground(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    tr('Disegna un livello, provalo e manda il codice agli amici: chi lo incolla qui gioca lo stesso campo.',
                        'Draw a level, try it and send the code to friends: whoever pastes it here plays the same board.'),
                    style: bodyStyle,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                          child: BigButton(tr('Nuovo livello', 'New level'),
                              onTap: () => _edit())),
                      const SizedBox(width: 10),
                      Expanded(
                          child: BigButton(tr('Importa codice', 'Import code'),
                              color: Tint.panel,
                              ink: Tint.text,
                              onTap: _import)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (Store.myLevels.isEmpty)
                    Text(tr('Non hai ancora livelli.', 'No levels yet.'),
                        style: const TextStyle(color: Tint.soft)),
                  for (var i = 0; i < Store.myLevels.length; i++)
                    Card(
                      color: Tint.deep,
                      child: ListTile(
                        title: Text(Store.myLevels[i].$1),
                        subtitle: Text(
                            tr('${decodeLevel(Store.myLevels[i].$2)?.map.length ?? 0} righe',
                                '${decodeLevel(Store.myLevels[i].$2)?.map.length ?? 0} rows'),
                            style: const TextStyle(color: Tint.soft)),
                        onTap: () => _edit(i),
                        trailing: IconButton(
                          tooltip: tr('Gioca', 'Play'),
                          icon: const Icon(Icons.play_arrow, color: Tint.brass),
                          onPressed: () {
                            final l = decodeLevel(Store.myLevels[i].$2);
                            if (l == null) return;
                            Navigator.of(context).push(MaterialPageRoute<void>(
                                builder: (_) => GameScreen(custom: l)));
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, this.index, this.code});
  final int? index;
  final String? code;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late List<List<String>> _map;
  String _tool = '#';
  int _ice = 5, _air = 75, _speed = 1, _current = 0;
  bool _dark = false, _jelly = false, _eel = false;
  late String _name;
  int? _index;

  static const _gravity = [850, 600, 430];

  @override
  void initState() {
    super.initState();
    _index = widget.index;
    _name = _index == null
        ? tr('Livello ${Store.myLevels.length + 1}', 'Level ${Store.myLevels.length + 1}')
        : Store.myLevels[_index!].$1;
    final l = widget.code == null ? null : decodeLevel(widget.code!);
    if (l != null) {
      _map = [for (final r in l.map) r.split('')];
      _ice = l.ice;
      _air = l.air.round();
      _speed = _gravity.indexWhere((g) => g <= l.gravity).clamp(0, 2);
      _current = l.current;
      _dark = l.dark;
      _jelly = l.jelly;
      _eel = l.eel;
    } else {
      _map = [
        for (final r in ['##....##', '###.####', '#.##v###', '####.###'])
          r.split(''),
      ];
    }
  }

  Level get _level => makeLevel(
        map: [for (final r in _map) r.join()],
        ice: _ice,
        air: _air,
        gravity: _gravity[_speed],
        current: _current,
        dark: _dark,
        jelly: _jelly,
        eel: _eel,
      );

  List<String> get _problems {
    final out = <String>[];
    for (var i = 0; i < _map.length; i++) {
      if (!_map[i].contains('.')) {
        out.add(tr('La riga ${i + 1} è piena: lasciaci almeno un buco.',
            'Row ${i + 1} is full: leave at least one gap.'));
      }
    }
    if (out.isEmpty) {
      final p = Game.custom(_level, seed: 1).path(300);
      if (p.isNotEmpty && p.last.y == rows - 1) {
        out.add(tr('La palombara arriva sul fondale da sola: chiudile la strada.',
            'The diver reaches the floor on her own: block her way.'));
      }
    }
    return out;
  }

  void _paint(Offset at, Size size) {
    final x = (at.dx / size.width * cols).floor();
    final y = (at.dy / size.height * _map.length).floor();
    if (x < 0 || x >= cols || y < 0 || y >= _map.length) return;
    if (_map[y][x] == _tool) return;
    setState(() => _map[y][x] = _tool);
  }

  void _save() {
    final code = encodeLevel(_level);
    setState(() {
      if (_index == null) {
        Store.myLevels.add((_name, code));
        _index = Store.myLevels.length - 1;
      } else {
        Store.myLevels[_index!] = (_name, code);
      }
      Store.saveMyLevels();
    });
  }

  Future<void> _share() async {
    _save();
    final code = encodeLevel(_level);
    await Clipboard.setData(ClipboardData(text: code));
    await Share.share(tr('Prova il mio livello di Sottoghiaccio: $code',
        'Try my Sottoghiaccio level: $code'));
  }

  Widget _toolButton(String ch) => Semantics(
        selected: _tool == ch,
        button: true,
        child: GestureDetector(
          onTap: () => setState(() => _tool = ch),
          child: Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Tint.deep,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: _tool == ch ? Tint.brass : Colors.transparent,
                  width: 3),
            ),
            child: CustomPaint(painter: _CellPainter(ch)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final problems = _problems;
    final ok = problems.isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(_name),
        backgroundColor: Tint.sea,
        actions: [
          if (_index != null)
            IconButton(
              tooltip: tr('Elimina', 'Delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                Store.myLevels.removeAt(_index!);
                Store.saveMyLevels();
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
      body: SeaBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                    tr('Scegli un blocco e tocca o trascina sul campo. La palombara parte in alto a sinistra.',
                        'Pick a block and tap or drag on the board. The diver starts at the top left.'),
                    style: bodyStyle),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final ch in _tile.keys) _toolButton(ch)],
                ),
                const SizedBox(height: 12),
                LayoutBuilder(builder: (context, box) {
                  final w = box.maxWidth;
                  final size = Size(w, w / cols * _map.length);
                  return GestureDetector(
                    onTapDown: (d) => _paint(d.localPosition, size),
                    onPanUpdate: (d) => _paint(d.localPosition, size),
                    child: CustomPaint(size: size, painter: _MapPainter(_map)),
                  );
                }),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(tr('Righe: ${_map.length}', 'Rows: ${_map.length}'),
                        style: bodyStyle),
                    const Spacer(),
                    IconButton.filledTonal(
                      onPressed: _map.length <= 2
                          ? null
                          : () => setState(() => _map.removeAt(0)),
                      icon: const Icon(Icons.remove),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: _map.length >= 8
                          ? null
                          : () => setState(
                              () => _map.insert(0, '##....##'.split(''))),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                for (final p in problems)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(p,
                        style: const TextStyle(
                            color: Tint.coral, fontWeight: FontWeight.w800)),
                  ),
                const SizedBox(height: 14),
                Text(tr('Ghiaccio ogni $_ice pezzi', 'Ice every $_ice pieces'),
                    style: bodyStyle),
                Slider(
                    value: _ice.toDouble(),
                    min: 3,
                    max: 9,
                    divisions: 6,
                    onChanged: (v) => setState(() => _ice = v.round())),
                Text(tr('Ossigeno: $_air secondi', 'Oxygen: $_air seconds'),
                    style: bodyStyle),
                Slider(
                    value: _air.toDouble(),
                    min: 40,
                    max: 150,
                    divisions: 22,
                    onChanged: (v) => setState(() => _air = v.round())),
                Text(tr('Velocità dei pezzi', 'Piece speed'), style: bodyStyle),
                const SizedBox(height: 6),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: 0, label: Text(tr('Lenta', 'Slow'))),
                    ButtonSegment(value: 1, label: Text(tr('Media', 'Medium'))),
                    ButtonSegment(value: 2, label: Text(tr('Veloce', 'Fast'))),
                  ],
                  selected: {_speed},
                  onSelectionChanged: (s) => setState(() => _speed = s.first),
                ),
                const SizedBox(height: 12),
                Text(tr('Corrente', 'Current'), style: bodyStyle),
                const SizedBox(height: 6),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: -1, label: Text(tr('Sinistra', 'Left'))),
                    ButtonSegment(value: 0, label: Text(tr('Nessuna', 'None'))),
                    ButtonSegment(value: 1, label: Text(tr('Destra', 'Right'))),
                  ],
                  selected: {_current},
                  onSelectionChanged: (s) => setState(() => _current = s.first),
                ),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('Buio', 'Darkness'), style: bodyStyle),
                    value: _dark,
                    onChanged: (v) => setState(() => _dark = v)),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('Meduse', 'Jellyfish'), style: bodyStyle),
                    value: _jelly,
                    onChanged: (v) => setState(() => _jelly = v)),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('Anguilla', 'Eel'), style: bodyStyle),
                    value: _eel,
                    onChanged: (v) => setState(() => _eel = v)),
                if (_map.any((r) => r.contains('x')))
                  Text(
                      tr('Con le casse esplosive arriva la piovra: si vince facendole scoppiare tutte.',
                          'Blast crates bring the octopus: you win by blowing them all up.'),
                      style: const TextStyle(color: Tint.soft)),
                const SizedBox(height: 16),
                BigButton(tr('Prova il livello', 'Try the level'),
                    onTap: ok
                        ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => GameScreen(custom: _level)))
                        : null),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: BigButton(tr('Salva', 'Save'),
                          color: Tint.panel,
                          ink: Tint.text,
                          onTap: ok
                              ? () {
                                  _save();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content:
                                              Text(tr('Salvato', 'Saved'))));
                                }
                              : null),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BigButton(tr('Condividi codice', 'Share code'),
                          color: Tint.brass,
                          ink: Tint.onBrass,
                          onTap: ok ? _share : null),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CellPainter extends CustomPainter {
  const _CellPainter(this.ch);
  final String ch;

  @override
  void paint(Canvas c, Size size) {
    final t = _tile[ch]!;
    if (t == Cell.empty) {
      c.drawRRect(
          RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)),
          Paint()
            ..color = Tint.soft
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
      return;
    }
    if (t == Cell.crab) {
      Art.crab(c, Offset.zero, size.width, 0);
    } else {
      Art.cell(c, Offset.zero, size.width, t, 1);
    }
  }

  @override
  bool shouldRepaint(_CellPainter old) => old.ch != ch;
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.map) : _snapshot = [for (final r in map) r.join()].join();
  final List<List<String>> map;
  final String _snapshot;

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / cols;
    final area = Offset.zero & size;
    c.drawRRect(
        RRect.fromRectAndRadius(area, const Radius.circular(10)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0E6470), Color(0xFF042730)],
          ).createShader(area));
    final grid = Paint()
      ..color = const Color(0x22EAFAF8)
      ..style = PaintingStyle.stroke;
    for (var y = 0; y < map.length; y++) {
      for (var x = 0; x < cols; x++) {
        final o = Offset(x * s, y * s);
        c.drawRect(o & Size(s, s), grid);
        final t = _tile[map[y][x]] ?? 0;
        if (t == Cell.crab) {
          Art.crab(c, o, s, 0);
        } else if (t != 0) {
          Art.cell(c, o, s, t, x * 7 + y * 5);
        }
      }
    }
    // La palombara parte qui.
    c.save();
    c.translate(s, -s * .9);
    c.scale(.8);
    Art.diver(c, s, 0, 0, 1, 0, idle: true);
    c.restore();
  }

  @override
  bool shouldRepaint(_MapPainter old) => old._snapshot != _snapshot;
}
