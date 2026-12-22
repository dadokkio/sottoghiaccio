import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../audio.dart';
import '../core/bot.dart';
import '../core/daily.dart';
import '../core/floors.dart';
import '../core/perks.dart';
import '../core/game.dart';
import '../core/levels.dart';
import '../core/stars.dart';
import '../i18n.dart';
import '../music.dart';
import '../online.dart';
import 'ranking_screen.dart';
import '../store.dart';
import '../trophies.dart';
import 'art.dart';
import 'board_painter.dart';
import 'legend.dart';
import 'shop_screen.dart';
import 'style.dart';

enum _Veil { none, intro, pause, outro, end }

class GameScreen extends StatefulWidget {
  const GameScreen(
      {super.key,
      this.level = 0,
      this.rival,
      this.descent = false,
      this.daily = false,
      this.custom,
      this.tutorial = false,
      this.online});
  final int level;

  /// Sfida del giorno: un solo tentativo.
  final bool daily;

  /// Livello fatto con l'editor.
  final Level? custom;

  /// Partita guidata per imparare i comandi.
  final bool tutorial;

  /// Sfida in diretta contro un'altra persona.
  final Match? online;

  /// Discesa a piani generati.
  final bool descent;

  /// Se c'è, è una sfida contro l'IA.
  final Skill? rival;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  late int _level = widget.level;
  late BoardView _me;
  BoardView? _foe;
  Bot? _bot;
  _Veil _veil = _Veil.none;
  String _hudKey = '';
  double _alarm = 0;
  int _outroBeat = 0;

  /// "Vieni qui" premuto: il gioco aspetta che tocchi una colonna.
  bool _aiming = false;
  int _depth = 0;
  final Perks _perks = Perks();
  final Random _rnd = Random();
  List<Perk> _offer = [];

  bool get _descent => widget.descent;
  bool get _daily => widget.daily;
  bool get _tutorial => widget.tutorial;
  bool get _adventure =>
      !_versus && !_descent && !_daily && !_tutorial && widget.custom == null;

  // Tutorial: un passo alla volta.
  int _step = 0;
  static const tutorialLevel = Level(
    ice: 99,
    air: 300,
    gravity: 1100,
    falling: [Cell.glass],
    map: ['##....##', '###.####', '#.######'],
  );
  List<(String, String)> get _steps => [
        ('move', tr('Sposta il pezzo con le frecce a sinistra.', 'Move the piece with the arrows on the left.')),
        ('rotate', tr('Ruotalo con il bottone azzurro.', 'Rotate it with the blue button.')),
        ('drop', tr('Fallo cadere con il bottone arancione.', 'Drop it with the orange button.')),
        ('line', tr('Completa una riga: sparisce e apre la strada.', 'Complete a line: it vanishes and opens the way.')),
        ('call', tr('Tocca Vieni qui, poi una colonna: la palombara ci va.', 'Tap Come here, then a column: the diver goes there.')),
        ('win', tr('Ora portala sul fondale, in basso.', 'Now get her to the sea floor, at the bottom.')),
      ];

  void _tut(String event) {
    if (!_tutorial || _step >= _steps.length) return;
    if (_steps[_step].$1 != event) return;
    setState(() => _step++);
    Sfx.play('signal');
  }

  String get _track => _descent
      ? (_depth >= 7 ? 'deep' : 'shallow')
      : (_adventure && _level >= 10) || (widget.custom?.dark ?? false)
          ? 'deep'
          : 'shallow';

  // Risultato della partita appena finita.
  Stars? _stars;
  int _newStars = 0;
  List<Trophy> _newTrophies = [];
  int _pearlsWon = 0;
  DailyResult? _dailyResult;
  Daily? _day;

  bool get _versus => widget.rival != null || widget.online != null;
  Match? get _net => widget.online;
  String get _foeName => _net?.foeName ?? widget.rival?.label ?? '';
  Game get _g => _me.game;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start(_level);
    _ticker = createTicker(_tick)..start();
    Music.start(_track);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Music.stop();
    _net?.close();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Music.resume();
    } else {
      _pause();
      Music.pause();
    }
  }

  void _start(int level) {
    final seed = Random().nextInt(1 << 30);
    final custom = widget.custom;
    if (_tutorial || custom != null) {
      _step = 0;
      _me = BoardView(Game.custom(custom ?? tutorialLevel,
          seed: seed, undos: _tutorial ? 9 : 3));
      _veil = _Veil.none;
      return;
    }
    _stars = null;
    _newStars = 0;
    _newTrophies = [];
    _pearlsWon = 0;
    if (_daily) {
      final day = _day = Daily.today();
      _me = BoardView(Game.custom(day.level, seed: day.seed, undos: 0));
      // Un solo tentativo: chi esce a metà conta come sconfitta.
      Store.saveDaily(day.key, _result(_me.game).encode());
      _veil = _Veil.none;
      return;
    }
    if (_descent) {
      _me = BoardView(Game.custom(makeFloor(_depth, _rnd),
          seed: seed, undos: 1 + _perks[Perk.undo], perks: _perks));
      _veil = _Veil.none;
      return;
    }
    final net = _net;
    if (net != null) {
      _level = net.level;
      _me = BoardView(Game(_level, seed: net.seed, undos: 0));
      _foe = BoardView(Game(_level, seed: net.seed, undos: 0));
      net.listen();
      _veil = _Veil.none;
    } else if (_versus) {
      final lv = versusLevels;
      _level = lv[Random().nextInt(lv.length)];
      _me = BoardView(Game(_level, seed: seed, undos: 0));
      final other = Game(_level, seed: seed, undos: 0);
      _foe = BoardView(other);
      _bot = Bot(other, widget.rival!);
      _veil = _Veil.none;
    } else {
      _level = level;
      _me = BoardView(Game(level, seed: seed));
      final intro = levels[level].intro;
      _veil = intro != null && !Store.seen.contains(intro)
          ? _Veil.intro
          : _Veil.none;
      if (_veil == _Veil.intro) Store.markSeen(intro!);
    }
  }

  void _tick(Duration now) {
    final ms = min(60.0, (now - _last).inMicroseconds / 1000);
    _last = now;
    if (_veil == _Veil.none && !_aiming) {
      _g.tick(ms);
      final foe = _foe;
      final net = _net;
      if (foe != null && net != null && _g.playing) {
        final s = net.foeState;
        if (s != null) applyState(foe.game, s);
        if (net.foeLeft && foe.game.playing) foe.game.status = Status.lose;
        net.attack(_g.attack);
        _g.attack = 0;
        _g.receiveRows(net.incoming);
        net.incoming = 0;
        net.send(_g);
      } else if (foe != null && _g.playing) {
        _bot!.tick(ms);
        foe.game.tick(ms);
        // Attacchi
        final out = _g.attack, incoming = foe.game.attack;
        _g.attack = 0;
        foe.game.attack = 0;
        foe.game.receiveRows(out);
        _g.receiveRows(incoming);
        foe.game.fx.clear();
      }
      _drain();
      if (_g.air <= 25 && _g.playing) {
        _alarm += ms;
        if (_alarm > 1300) {
          _alarm = 0;
          Sfx.play('low');
        }
      }
      if (!_g.playing || !(foe?.game.playing ?? true)) _beginOutro();
    } else if (_veil == _Veil.outro) {
      final k = _me.clock - (_me.outroAt ?? _me.clock);
      if (_me.outroWin && _outroBeat == 0 && k > 3000) {
        _outroBeat = 1;
        Sfx.play('crate');
        _buzz(HapticFeedback.mediumImpact);
      }
      if (_me.outroWin && _outroBeat == 1 && k > 3400) {
        _outroBeat = 2;
        Sfx.play('win');
      }
      if (k > (_me.outroWin ? 5800 : 1300)) _finish();
    }
    if (_veil == _Veil.none && _g.playing) {
      final near = (3 - (_g.diver.y - _g.ice)) / 3;
      final thin = (30 - _g.air) / 30;
      Music.danger(max(near, thin));
    } else {
      Music.danger(0);
    }
    _me.advance(ms);
    _foe?.advance(ms);
    _frame.value++;
    final k = [
      _level, _depth, _g.pieces, _g.left, _g.signals, _g.holdUsed, _g.undos, //
      _g.canUndo, _g.ice, _veil, _aiming,
    ].join(' ');
    if (k != _hudKey) setState(() => _hudKey = k);
  }

  void _drain() {
    for (final f in _g.fx) {
      _me.flashes.add(Flash(f, _me.clock));
      switch (f.kind) {
        case FxKind.lock:
          Sfx.play('lock');
          _buzz(HapticFeedback.lightImpact);
        case FxKind.line:
          _tut('line');
          Sfx.play(f.n > 1 ? 'lines' : 'line');
          _buzz(HapticFeedback.mediumImpact);
        case FxKind.lost:
          Sfx.play('lost');
        case FxKind.glass:
          Sfx.play('glass');
        case FxKind.bubble:
          Sfx.play('bubble');
        case FxKind.crate:
          Sfx.play('crate');
          _buzz(HapticFeedback.mediumImpact);
        case FxKind.ice:
          Sfx.play('ice');
        case FxKind.sos:
          Sfx.play('sos');
        case FxKind.attack:
          _buzz(HapticFeedback.heavyImpact);
        case FxKind.eel:
          Sfx.play('bubble');
        case FxKind.boss:
          Sfx.play('lines');
          _buzz(HapticFeedback.heavyImpact);
      }
    }
    _g.fx.clear();
  }

  bool get _won => _versus
      ? _g.status == Status.win ||
          (_g.playing && _foe!.game.status == Status.lose)
      : _g.status == Status.win;

  void _beginOutro() {
    _net?.send(_g, force: true);
    _me.outroAt = _me.clock;
    _me.outroWin = _won;
    _outroBeat = 0;
    if (!_won) {
      Sfx.play('lose');
      _buzz(HapticFeedback.heavyImpact);
    }
    setState(() => _veil = _Veil.outro);
  }

  DailyResult _result(Game g) => DailyResult(
        won: g.status == Status.win,
        pieces: g.pieces,
        crates: g.crates,
        seconds: (g.time / 1000).round(),
        depth: g.deepest / (rows - 1),
      );

  /// Statistiche, stelle, sfida del giorno e trofei.
  void _record() {
    final g = _g;
    // Tutorial e livelli fatti in casa non danno perle né trofei.
    if (_tutorial || widget.custom != null) {
      _pearlsWon = 0;
      return;
    }
    Store.addStat('games');
    Store.addStat('lines', g.lines);
    Store.addStat('crates', g.crates);
    Store.addStat('glass', g.glass);
    Store.addStat('combos', g.combos);
    Store.addStat('pieces', g.pieces);
    if (_won) Store.addStat('wins');
    if (_versus && _won && widget.rival == Skill.fierce) Store.addStat('fierce');
    if (_adventure) {
      final st = _stars = Stars.of(g, parFor(_level));
      _newStars = Store.addStars(_level, st.mask);
    }
    final day = _day;
    if (_daily && day != null) {
      final r = _dailyResult = _result(g);
      Store.saveDaily(day.key, r.encode());
      final yesterday =
          Daily(day.date.subtract(const Duration(days: 1))).seed;
      final last = Store.stat('dailyLast');
      if (last != day.seed) {
        Store.setStat(
            'streak', last == yesterday ? Store.stat('streak') + 1 : 1);
        Store.setStat('dailyLast', day.seed);
        Store.maxStat('bestStreak', Store.stat('streak'));
      }
    }
    var pearls = g.combos * 2;
    if (_won) pearls += 5 + g.crates * 3;
    pearls += 5 * bits(_newStars);
    if (_daily && _won) pearls += 15;
    _pearlsWon = pearls;
    Store.addStat('pearls', pearls);
    _newTrophies = checkTrophies();
    if (_daily) Rankings.sync();
  }

  void _finish() {
    if (_veil != _Veil.outro) return;
    _record();
    if (_won) {
      if (_descent) {
        _depth++;
        Store.reachedDepth(_depth);
        Rankings.sync();
        _offer = _depth % 3 == 0 ? _perks.offer(_rnd) : [];
      } else if (!_versus) {
        Store.reached(min(levels.length - 1, _level + 1));
      }
    }
    setState(() => _veil = _Veil.end);
  }

  void _buzz(Future<void> Function() f) {
    if (Store.haptics) f();
  }

  void _pause() {
    if (_veil == _Veil.none && mounted) setState(() => _veil = _Veil.pause);
  }

  void _resume() => setState(() => _veil = _Veil.none);

  void _again(int level) => setState(() {
        _aiming = false;
        _start(level);
      });

  void _undo() {
    if (_g.undo()) {
      _me.snap();
      _resume();
    }
  }

  void _do(bool Function() action, String sound) {
    if (_veil != _Veil.none || !_g.playing) return;
    if (_aiming && action != _toggleAim) return;
    if (action()) Sfx.play(sound);
  }

  void _left() {
    _do(() => _g.shift(-1), 'move');
    _tut('move');
  }

  void _right() {
    _do(() => _g.shift(1), 'move');
    _tut('move');
  }

  void _rotate() {
    _do(_g.rotate, 'rotate');
    _tut('rotate');
  }

  void _soft() => _do(_g.softDrop, 'move');
  void _drop() {
    // Un doppio tocco non deve far cadere anche il pezzo dopo.
    if (_veil != _Veil.none || _aiming || _g.time - _g.spawnedAt < 250) return;
    _g.drop();
    _tut('drop');
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _veil != _Veil.none,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _pause();
        },
        child: Scaffold(
          body: SeaBackground(
            child: SafeArea(
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                    child: Column(
                      children: [
                        _header(),
                        const SizedBox(height: 6),
                        _airBar(),
                        const SizedBox(height: 8),
                        if (_tutorial) _banner(),
                        Expanded(child: _field()),
                        const SizedBox(height: 10),
                        _pad(),
                      ],
                    ),
                  ),
                  if (_veil == _Veil.outro)
                    Positioned.fill(child: _skip())
                  else if (_veil != _Veil.none)
                    Positioned.fill(child: _overlay()),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _header() => Row(
        children: [
          Expanded(
            child: Text(
              _versus
                  ? (_net != null ? tr('Online', 'Online') : tr('Sfida l’IA', 'Versus AI'))
                  : _tutorial
                      ? tr('Tutorial', 'Tutorial')
                      : widget.custom != null
                          ? tr('Il tuo livello', 'Your level')
                          : _daily
                      ? tr('Sfida del giorno', 'Daily challenge')
                      : _descent
                      ? tr('Piano ${_depth + 1}', 'Floor ${_depth + 1}')
                      : tr('Livello ${_level + 1}', 'Level ${_level + 1}'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
          ),
          if (!_versus)
            _chip(tr('Annulla ${_g.undos}', 'Undo ${_g.undos}'), _g.canUndo ? _undo : null),
          const SizedBox(width: 8),
          _chip(tr('Pausa', 'Pause'), _pause),
        ],
      );

  Widget _chip(String label, VoidCallback? onTap) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Tint.panel,
          foregroundColor: Tint.text,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: onTap,
        child: Text(label),
      );

  Widget _airBar() => ValueListenableBuilder<int>(
        valueListenable: _frame,
        builder: (_, __, ___) => Row(
          children: [
            Text(tr('Ossigeno', 'Oxygen')),
            const SizedBox(width: 10),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: LinearProgressIndicator(
                  minHeight: 14,
                  value: _g.air / 100,
                  backgroundColor: const Color(0xFF02171D),
                  color: _g.air <= 25 ? Tint.coral : Tint.air,
                ),
              ),
            ),
            SizedBox(
              width: 38,
              child: Text('${_g.air.ceil()}', textAlign: TextAlign.right),
            ),
          ],
        ),
      );

  Widget _banner() => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
            color: Tint.brass, borderRadius: BorderRadius.circular(12)),
        child: Text(
          _step < _steps.length
              ? '${_step + 1}/${_steps.length} · ${_steps[_step].$2}'
              : tr('Bravissima! Tutorial finito.', 'Well done! Tutorial finished.'),
          style: const TextStyle(
              color: Tint.onBrass, fontSize: 16, fontWeight: FontWeight.w800),
        ),
      );

  /// Fine del tutorial o di un livello dell'editor.
  List<Widget> _simpleCard(String stats) {
    if (_tutorial && _won) Store.finishTutorial();
    return [
      Text(
          _won
              ? (_tutorial ? tr('Pronta a immergerti', 'Ready to dive') : tr('Fondale raggiunto', 'Sea floor reached'))
              : _why(_g.cause).$1,
          style: titleStyle),
      const SizedBox(height: 10),
      Text(
          _won
              ? (_tutorial
                  ? tr('Ora conosci tutti i comandi. Nella Guida trovi i blocchi speciali e le creature.', 'You know all the controls now. The Guide explains special blocks and creatures.')
                  : stats)
              : _why(_g.cause).$2,
          style: bodyStyle),
      const SizedBox(height: 16),
      if (_tutorial && _won)
        BigButton(tr('Gioca il livello 1', 'Play level 1'),
            onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const GameScreen())))
      else
        BigButton(tr('Riprova', 'Try again'), onTap: () => _again(0)),
      _exit,
    ];
  }

  Widget _field() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: _Gestures(
              onLeft: _left,
              onRight: _right,
              onSoft: _soft,
              onTap: _tapBoard,
              onDrop: _drop,
              pieceNumber: () => _g.pieces,
              child: AspectRatio(
                aspectRatio: cols / rows,
                child: CustomPaint(painter: BoardPainter(_me, _frame)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 104,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(width: 104, child: _side()),
            ),
          ),
        ],
      );

  Widget _side() {
    final foe = _foe;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (foe != null) ...[
          Text(_foeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Tint.soft)),
          const SizedBox(height: 4),
          CustomPaint(
            size: const Size(88, 88 * rows / cols),
            painter: BoardPainter(foe, _frame, small: true),
          ),
          const SizedBox(height: 8),
        ],
        Text(tr('Prossimi', 'Next')),
        for (final k in _g.queue.take(foe == null ? 2 : 1))
          CustomPaint(size: const Size(92, 46), painter: PiecePainter(k)),
        const SizedBox(height: 6),
        _tile(
          onTap: _g.holdUsed ? null : () => _do(_g.hold, 'rotate'),
          color: Tint.panel,
          child: Column(
            children: [
              Text(tr('Riserva', 'Hold')),
              CustomPaint(
                  size: const Size(92, 38), painter: PiecePainter(_g.held)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _tile(
          color: Tint.ice,
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Tint.onIce),
            textAlign: TextAlign.center,
            child: Column(
              children: [
                Text(tr('Ghiaccio tra', 'Ice in')),
                Text('${_g.left}',
                    style: const TextStyle(
                        fontSize: 26,
                        height: 1.1,
                        fontWeight: FontWeight.w900)),
                Text(_g.left == 1 ? tr('pezzo', 'piece') : tr('pezzi', 'pieces')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(tr('Segnali: ${_g.signals}', 'Signals: ${_g.signals}'),
            style: const TextStyle(color: Tint.brass)),
        const SizedBox(height: 4),
        for (final (label, action) in [
          (tr('Fermati', 'Stop'), _g.signalStop),
          (_aiming ? tr('Annulla', 'Cancel') : tr('Vieni qui', 'Come here'), _toggleAim),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _tile(
              onTap: _g.signals == 0 ? null : () => _do(action, 'rotate'),
              color: _g.signals == 0 ? Tint.panel : Tint.brass,
              child: SizedBox(
                height: 34,
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _g.signals == 0 ? Tint.soft : Tint.onBrass,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tile(
          {required Widget child, required Color color, VoidCallback? onTap}) =>
      Material(
        color: color,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 104,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: child,
          ),
        ),
      );

  bool _toggleAim() {
    setState(() => _aiming = !_aiming);
    _me.aiming = _aiming;
    return true;
  }

  void _tapBoard(int column) {
    if (!_aiming) return _rotate();
    _aiming = false;
    _me.aiming = false;
    if (_g.signalCall(column)) {
      Sfx.play('signal');
      _tut('call');
    }
    setState(() {});
  }

  void _holdPiece() => _do(_g.hold, 'rotate');

  /// Comandi in stile console: croce a sinistra, due bottoni tondi a destra.
  Widget _pad() {
    final sides = [_dpad(), _buttons()];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: Store.leftHanded ? sides.reversed.toList() : sides,
    );
  }

  Widget _dpad() {
    const a = 44.0;
    Widget arm(double left, double top, IconData icon, String name,
            VoidCallback f, {bool repeat = false}) =>
        Positioned(
          left: left,
          top: top,
          child: _PadButton(
              icon: icon,
              name: name,
              onPress: f,
              repeat: repeat,
              size: const Size(a, a)),
        );
    return SizedBox(
      width: a * 3,
      height: a * 3,
      child: Stack(
        children: [
          Positioned(
            left: a - 2,
            top: a - 2,
            child: Container(
                width: a + 4, height: a + 4, color: Tint.panel),
          ),
          arm(a, 0, Icons.keyboard_arrow_up, tr('Riserva', 'Hold'),
              _holdPiece),
          arm(0, a, Icons.keyboard_arrow_left, tr('Sinistra', 'Left'), _left,
              repeat: true),
          arm(a * 2, a, Icons.keyboard_arrow_right, tr('Destra', 'Right'),
              _right,
              repeat: true),
          arm(a, a * 2, Icons.keyboard_arrow_down, tr('Scendi', 'Down'),
              _soft,
              repeat: true),
        ],
      ),
    );
  }

  Widget _buttons() => SizedBox(
        width: 156,
        height: a3,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              bottom: Store.swapButtons ? null : 0,
              top: Store.swapButtons ? 0 : null,
              child: _PadButton(
                icon: Icons.vertical_align_bottom,
                caption: tr('Cala', 'Drop'),
                onPress: _drop,
                round: true,
                color: Tint.coral,
                ink: Tint.onCoral,
              ),
            ),
            Positioned(
              right: 0,
              top: Store.swapButtons ? null : 0,
              bottom: Store.swapButtons ? 0 : null,
              child: _PadButton(
                icon: Icons.rotate_right,
                caption: tr('Ruota', 'Rotate'),
                onPress: _rotate,
                round: true,
                color: Tint.air,
                ink: Tint.deep,
              ),
            ),
          ],
        ),
      );

  static const a3 = 132.0;

  // ---- schermate sopra il gioco ----

  Widget _overlay() => ColoredBox(
        color: const Color(0xF5021A21),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: switch (_veil) {
                  _Veil.intro => _introCard(),
                  _Veil.pause => _pauseCard(),
                  _Veil.end => _endCard(),
                  _Veil.none || _Veil.outro => const [],
                },
              ),
            ),
          ),
        ),
      );

  /// Durante la scena finale un tocco la salta.
  Widget _skip() => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 84),
            child: _me.outroWin
                ? Text(tr('Tocca per continuare', 'Tap to continue'),
                    style: const TextStyle(color: Tint.soft))
                : const SizedBox(),
          ),
        ),
      );

  Widget get _exit => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: BigButton(tr('Torna al menu', 'Back to menu'),
            color: Tint.panel,
            ink: Tint.text,
            onTap: () => Navigator.of(context).pop()),
      );

  List<Widget> _introCard() => [
        Text(tr('Livello ${_level + 1}', 'Level ${_level + 1}'), style: titleStyle),
        const SizedBox(height: 12),
        if (_level == 0) ...[
          Text(
            tr('La palombara cammina da sola: i pallini gialli mostrano i suoi prossimi passi. Aprile la strada con le righe, oppure guidala su vetri e casse.\n\n', 'The diver walks on her own: the yellow dots show her next steps. Clear lines to open her way, or guide her onto glass and crates.\n\n') +
            tr('Sul campo: trascina per spostare, tocca per ruotare, scorri veloce in basso per far cadere.', 'On the board: drag to move, tap to rotate, swipe down fast to drop.'),
            style: bodyStyle,
          ),
          const SizedBox(height: 12),
        ],
        Legend([levels[_level].intro!]),
        const SizedBox(height: 12),
        BigButton(tr('Immergiti', 'Dive in'), onTap: _resume),
      ];

  List<Widget> _pauseCard() => [
        Text(tr('Pausa', 'Pause'), style: titleStyle),
        const SizedBox(height: 14),
        BigButton(tr('Riprendi', 'Resume'), onTap: _resume),
        const SizedBox(height: 10),
        BigButton(
          Sfx.muted ? tr('Suoni: no', 'Sound: off') : tr('Suoni: sì', 'Sound: on'),
          color: Tint.panel,
          ink: Tint.text,
          onTap: () => setState(() => Store.setMuted(!Sfx.muted)),
        ),
        _exit,
        if (_adventure) ...[
          const SizedBox(height: 18),
          Text(tr('Stelle di questo livello', 'Stars in this level'),
              style: const TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          ..._starGoals(null),
        ],
        if (_descent && !_perks.isEmpty) ...[
          const SizedBox(height: 18),
          Text(tr('Potenziamenti: ${_perks.summary}', 'Upgrades: ${_perks.summary}'), style: bodyStyle),
        ],
        const SizedBox(height: 18),
        Legend(specialInfo.keys),
      ];

  List<Widget> _endCard() {
    final g = _g;
    final stats = tr(
        '${g.pieces} pezzi, ${g.lines} righe, ${g.crates} casse, '
            '${(g.time / 1000).round()} secondi.',
        '${g.pieces} pieces, ${g.lines} lines, ${g.crates} crates, '
            '${(g.time / 1000).round()} seconds.');
    if (_descent) return _descentCard(stats);
    if (_daily) return _dailyCard();
    if (_tutorial || widget.custom != null) return _simpleCard(stats);
    if (_versus) {
      final f = _foe!.game;
      final why = _won
          ? (g.status == Status.win
              ? tr('Sei arrivato sul fondale per primo.', 'You reached the sea floor first.')
              : _net?.foeLeft == true
                  ? tr('${_foeName} ha lasciato la partita.', '${_foeName} left the game.')
                  : tr('La tua avversaria non ce l’ha fatta.', 'Your rival didn’t make it.'))
          : (f.status == Status.win
              ? tr('L’altra palombara è arrivata prima.', 'The other diver got there first.')
              : _why(g.cause).$2);
      return [
        Text(_won ? tr('Hai vinto', 'You win') : tr('Hai perso', 'You lose'), style: titleStyle),
        const SizedBox(height: 10),
        Text('$why\n$stats', style: bodyStyle),
        ..._trophyLines(),
        const SizedBox(height: 16),
        if (_net == null)
          BigButton(tr('Rivincita', 'Rematch'), onTap: () => _again(0)),
        _exit,
      ];
    }
    if (_won) {
      final last = _level == levels.length - 1;
      return [
        Text(last ? tr('Abissi conquistati', 'The deep is yours') : tr('Fondale raggiunto', 'Sea floor reached'),
            style: titleStyle),
        const SizedBox(height: 10),
        Text(stats, style: bodyStyle),
        const SizedBox(height: 14),
        ..._starGoals(_stars),
        ..._trophyLines(),
        const SizedBox(height: 16),
        BigButton(last ? tr('Rigioca il ${levels.length}', 'Replay level ${levels.length}') : tr('Livello ${_level + 2}', 'Level ${_level + 2}'),
            onTap: () => _again(last ? _level : _level + 1)),
        _exit,
      ];
    }
    final (title, text) = _why(g.cause);
    return [
      Text(title, style: titleStyle),
      const SizedBox(height: 10),
      Text(text, style: bodyStyle),
      const SizedBox(height: 16),
      if (g.cause != Cause.air && g.canUndo) ...[
        BigButton(tr('Annulla l’ultimo pezzo (${g.undos})', 'Undo last piece (${g.undos})'),
            color: Tint.brass, ink: Tint.onBrass, onTap: _undo),
        const SizedBox(height: 10),
      ],
      BigButton(tr('Riprova', 'Try again'), onTap: () => _again(_level)),
      _exit,
    ];
  }

  /// Le tre stelle: obiettivi in pausa, risultato a fine livello.
  List<Widget> _starGoals(Stars? got) {
    final par = parFor(_level);
    final treasure = switch (treasureGoal(levels[_level])) {
      TreasureGoal.crates => tr('Apri tutte le casse del campo senza perderne',
          'Open every crate on the board without losing one'),
      TreasureGoal.glass => tr('Fai rompere tutti i vetri del campo',
          'Have every pane of glass on the board broken'),
      TreasureGoal.keep => tr('Non perdere nessuna cassa', 'Lose no crate'),
    };
    final had = Store.starsOf(_level);
    final goals = [
      (tr('Arriva sul fondale', 'Reach the sea floor'), got?.won, 1),
      (treasure, got?.treasure, 2),
      (tr('Arriva entro $par pezzi', 'Get there within $par pieces'),
          got?.quick, 4),
    ];
    return [
      for (final (text, ok, bit) in goals)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Icon(
                (ok ?? (had & bit != 0)) ? Icons.star : Icons.star_border,
                color: Tint.brass,
                size: 26,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: bodyStyle)),
              if (_newStars & bit != 0)
                Text(tr('nuova!', 'new!'),
                    style: const TextStyle(
                        color: Tint.brass, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
    ];
  }

  List<Widget> _trophyLines() => [
        if (_pearlsWon > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                PearlCount(_pearlsWon),
                const SizedBox(width: 8),
                Text(tr('perle trovate', 'pearls found'),
                    style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
        for (final t in _newTrophies)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, color: Tint.brass),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(tr('Trofeo: ${t.title}', 'Trophy: ${t.title}'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
      ];

  List<Widget> _dailyCard() {
    final r = _dailyResult ?? _result(_g);
    final text = r.share(_day?.label ?? '', tr);
    return [
      Text(r.won ? tr('Sfida superata', 'Challenge cleared') : tr('Sfida finita', 'Challenge over'),
          style: titleStyle),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Tint.deep, borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: bodyStyle),
      ),
      const SizedBox(height: 10),
      Text(
          tr('Serie: ${Store.stat('streak')} giorni di fila. Torna domani per una sfida nuova.',
              'Streak: ${Store.stat('streak')} days in a row. Come back tomorrow for a new one.'),
          style: const TextStyle(color: Tint.soft)),
      ..._trophyLines(),
      const SizedBox(height: 16),
      BigButton(tr('Condividi il risultato', 'Share your result'),
          color: Tint.brass,
          ink: Tint.onBrass,
          onTap: () => Share.share(text)),
      const SizedBox(height: 10),
      _rankButton(),
      _exit,
    ];
  }

  Widget _rankButton() => BigButton(tr('Classifica', 'Leaderboard'),
      color: Tint.panel,
      ink: Tint.text,
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => RankingScreen(descent: _descent))));

  List<Widget> _descentCard(String stats) {
    final g = _g;
    if (_won) {
      return [
        Text(tr('Piano $_depth superato', 'Floor $_depth cleared'), style: titleStyle),
        const SizedBox(height: 10),
        Text(stats, style: bodyStyle),
        ..._trophyLines(),
        const SizedBox(height: 16),
        if (_offer.isEmpty)
          BigButton(tr('Scendi al piano ${_depth + 1}', 'Go down to floor ${_depth + 1}'), onTap: () => _again(0))
        else ...[
          Text(tr('Scegli un potenziamento', 'Pick an upgrade'),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          for (final p in _offer) _perkTile(p),
        ],
        _exit,
      ];
    }
    final (title, text) = _why(g.cause);
    return [
      Text(title, style: titleStyle),
      const SizedBox(height: 10),
      Text(tr('$text\n\nPiani superati: $_depth. Record: ${Store.bestDepth}.', '$text\n\nFloors cleared: $_depth. Best: ${Store.bestDepth}.'),
          style: bodyStyle),
      const SizedBox(height: 16),
      if (g.cause != Cause.air && g.canUndo) ...[
        BigButton(tr('Annulla l’ultimo pezzo (${g.undos})', 'Undo last piece (${g.undos})'),
            color: Tint.brass, ink: Tint.onBrass, onTap: _undo),
        const SizedBox(height: 10),
      ],
      BigButton(tr('Nuova discesa', 'New descent'), onTap: () {
        _depth = 0;
        _perks.counts.clear();
        _again(0);
      }),
      const SizedBox(height: 10),
      _rankButton(),
      _exit,
    ];
  }

  Widget _perkTile(Perk p) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Tint.brass,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              _perks.add(p);
              _offer = [];
              _again(0);
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: _perks[p] > 0
                        ? tr('${p.label} (ne hai ${_perks[p]})\n', '${p.label} (you have ${_perks[p]})\n')
                        : '${p.label}\n',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  TextSpan(text: p.text),
                ]),
                style: const TextStyle(
                    color: Tint.onBrass, fontSize: 15, height: 1.35),
              ),
            ),
          ),
        ),
      );

  static (String, String) _why(Cause c) => switch (c) {
        Cause.ice => (
            tr('Presa dal ghiaccio', 'Caught by the ice'),
            tr('Il ghiaccio l’ha raggiunta. Due righe in un colpo solo lo fanno risalire.', 'The ice reached her. Clearing two lines at once pushes it back up.')
          ),
        Cause.air => (
            tr('Ossigeno finito', 'Out of oxygen'),
            tr('Una cassa d’aria vale quanto quattro righe insieme.', 'One air crate is worth as much as four lines at once.')
          ),
        _ => (
            tr('Pozzo ostruito', 'Shaft blocked'),
            tr('Le macerie sono arrivate fino al ghiaccio e non c’era posto per un altro pezzo.', 'The rubble reached the ice and there was no room for another piece.')
          ),
      };
}

/// Trascina per spostare, tocca per ruotare, scorri in basso per far cadere.
class _Gestures extends StatefulWidget {
  const _Gestures({
    required this.onLeft,
    required this.onRight,
    required this.onSoft,
    required this.onTap,
    required this.onDrop,
    required this.pieceNumber,
    required this.child,
  });
  final VoidCallback onLeft, onRight, onSoft, onDrop;

  /// Tocco semplice, con la colonna toccata.
  final void Function(int column) onTap;
  final int Function() pieceNumber;
  final Widget child;

  @override
  State<_Gestures> createState() => _GesturesState();
}

class _GesturesState extends State<_Gestures> {
  static const _unit = 24.0;
  int? _pointer;
  Offset _from = Offset.zero;
  Offset _at = Offset.zero;
  Duration _since = Duration.zero;
  bool _moved = false;
  int _piece = 0;

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (_pointer != null) return;
          _pointer = e.pointer;
          _from = _at = e.position;
          _since = e.timeStamp;
          _moved = false;
          _piece = widget.pieceNumber();
        },
        onPointerMove: (e) {
          if (e.pointer != _pointer || _piece != widget.pieceNumber()) return;
          while ((e.position.dx - _at.dx).abs() >= _unit) {
            final d = (e.position.dx - _at.dx).sign;
            _at = _at.translate(d * _unit, 0);
            _moved = true;
            d < 0 ? widget.onLeft() : widget.onRight();
          }
          if ((e.timeStamp - _since).inMilliseconds > 200) {
            while (e.position.dy - _at.dy >= _unit) {
              _at = _at.translate(0, _unit);
              _moved = true;
              widget.onSoft();
            }
          }
        },
        onPointerUp: (e) {
          if (e.pointer != _pointer) return;
          _pointer = null;
          if (_piece != widget.pieceNumber()) return;
          final d = e.position - _from;
          final ms = (e.timeStamp - _since).inMilliseconds;
          if (d.dy > 45 && d.dy > d.dx.abs() * 1.5 && ms <= 260) {
            widget.onDrop();
          } else if (!_moved && d.distance < 14 && ms < 350) {
            final w = context.size?.width ?? 1;
            widget.onTap(
                (e.localPosition.dx / w * cols).floor().clamp(0, cols - 1));
          }
        },
        onPointerCancel: (e) {
          if (e.pointer == _pointer) _pointer = null;
        },
        child: widget.child,
      );
}

/// Risponde appena toccato; le frecce si ripetono tenendo premuto.
class _PadButton extends StatefulWidget {
  const _PadButton({
    required this.icon,
    required this.onPress,
    this.caption,
    this.name,
    this.repeat = false,
    this.round = false,
    this.size = const Size(64, 64),
    this.color = Tint.panel,
    this.ink = Tint.text,
  });
  final IconData icon;
  final VoidCallback onPress;

  /// Scritta sotto un bottone tondo.
  final String? caption;
  final String? name;
  final bool repeat;
  final bool round;
  final Size size;
  final Color color;
  final Color ink;

  @override
  State<_PadButton> createState() => _PadButtonState();
}

class _PadButtonState extends State<_PadButton> {
  Timer? _timer;
  bool _down = false;

  void _press() {
    setState(() => _down = true);
    widget.onPress();
    if (!widget.repeat) return;
    _timer = Timer(const Duration(milliseconds: 220), () {
      _timer = Timer.periodic(
          const Duration(milliseconds: 65), (_) => widget.onPress());
    });
  }

  void _release() {
    _timer?.cancel();
    if (mounted) setState(() => _down = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final face = AnimatedScale(
      scale: _down ? .92 : 1,
      duration: const Duration(milliseconds: 60),
      child: Container(
        width: widget.size.width,
        height: widget.size.height,
        decoration: BoxDecoration(
          color: widget.color,
          shape: widget.round ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: widget.round ? null : BorderRadius.circular(8),
          boxShadow: _down
              ? null
              : const [
                  BoxShadow(
                      color: Color(0x66000000),
                      offset: Offset(0, 3),
                      blurRadius: 0),
                ],
        ),
        child: Icon(widget.icon,
            size: widget.round ? 30 : 32, color: widget.ink),
      ),
    );
    return Semantics(
      button: true,
      label: widget.name ?? widget.caption,
      excludeSemantics: true,
      onTap: widget.onPress,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _press(),
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: widget.caption == null
            ? face
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  face,
                  const SizedBox(height: 4),
                  Text(
                    widget.caption!,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
      ),
    );
  }
}
