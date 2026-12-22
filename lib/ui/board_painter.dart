import 'dart:math';

import 'package:flutter/material.dart';

import '../core/game.dart';
import '../i18n.dart';
import '../store.dart';
import 'art.dart';
import 'cosmetics.dart';
import 'style.dart';

/// Scritta o lampo che svanisce in un secondo.
class Flash {
  Flash(this.fx, this.born);
  final Fx fx;
  final double born;
}

/// Quello che serve a disegnare una partita: stato più animazioni.
class BoardView {
  BoardView(this.game) { snap(); }
  Game game;
  double clock = 0;
  double dx = 0;
  double dy = 0;
  List<Flash> flashes = [];

  /// Inizio della scena finale (tempo di `clock`), null se non c'è.
  /// Si sta scegliendo la colonna per "Vieni qui".
  bool aiming = false;

  double? outroAt;
  bool outroWin = false;

  void snap() {
    dx = game.diver.x.toDouble();
    dy = game.diver.y.toDouble();
    flashes = [];
    outroAt = null;
  }

  void advance(double ms) {
    clock += ms;
    final k = 1 - exp(-ms / 75);
    dx += (game.diver.x - dx) * k;
    dy += (game.diver.y - dy) * k;
    flashes.removeWhere((f) => clock - f.born > 1000);
  }
}

class BoardPainter extends CustomPainter {
  BoardPainter(this.view, Listenable frame, {this.small = false})
      : super(repaint: frame);
  final BoardView view;

  /// Campo dell'avversario: niente anteprime e scritte.
  final bool small;

  static const _towers = [
    (0.0, 7.0, 1.6), (1.9, 5.0, 1.2), (3.5, 8.0, 1.5), (5.3, 6.0, 1.0), //
    (6.6, 4.0, 1.4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final g = view.game;
    final t = view.clock;
    final s = size.width / cols;
    final w = size.width, h = s * rows;
    final area = Rect.fromLTWH(0, 0, w, h);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(area, Radius.circular(s * .35)));
    final bed = currentSeabed;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bed.top, bed.bottom],
        ).createShader(area),
    );
    final city = Paint()..color = bed.city;
    for (final (x, tall, wide) in _towers) {
      canvas.drawPath(
        Path()
          ..moveTo(x * s, h)
          ..lineTo(x * s, h - tall * s)
          ..lineTo((x + wide / 2) * s, h - (tall + .8) * s)
          ..lineTo((x + wide) * s, h - tall * s)
          ..lineTo((x + wide) * s, h)
          ..close(),
        city,
      );
    }
    if (!small) {
      final foam = Paint()..color = const Color(0x33BDF0EE);
      for (var i = 0; i < 9; i++) {
        final y = h - (t * .02 * (1 + i % 3) + i * 97) % h;
        canvas.drawCircle(
          Offset((i * 37 % 100) / 100 * w + sin(t / 900 + i) * 5, y),
          1.5 + i % 3,
          foam,
        );
      }
    }
    // Fondale
    canvas.drawRect(Rect.fromLTWH(0, (rows - 1) * s, w, s),
        Paint()..color = const Color(0x30FFCB45));
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final k = g.grid[y][x];
        if (k != 0) {
          Art.cell(canvas, Offset(x * s, y * s), s, k, x * 7 + y * 5);
        }
      }
    }
    canvas.drawRect(Rect.fromLTWH(0, h - 3, w, 3), Paint()..color = Tint.brass);

    if (g.playing && !g.broken) _falling(canvas, g, s);
    _critters(canvas, g, s, t);
    _walker(canvas, g, s, t, h);
    if (g.level.dark && !small) _dark(canvas, g, s, w, h);
    if (g.level.current != 0 && !small) _flow(canvas, g, s, w, h, t);
    if (g.level.boss) _octopus(canvas, g, s, w, h, t);
    _ice(canvas, g, s, w);
    if (g.playing && !g.broken) _cut(canvas, g, s);
    if (!small) _flashes(canvas, g, s, w, t);
    if (!small && view.aiming) _aim(canvas, g, s, w, h);
    if (!small) _outro(canvas, g, s, w, h, t);
    canvas.restore();
  }

  void _falling(Canvas canvas, Game g, double s) {
    if (!small) {
      final edge = Paint()
        ..color = const Color(0xCCFFB8A3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      for (final (x, y) in g.landing().cells) {
        if (y >= g.ice) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x * s + 2.5, y * s + 2.5, s - 5, s - 5),
              Radius.circular(s * .12),
            ),
            edge,
          );
        }
      }
    }
    final cells = g.piece.cells;
    for (var i = 0; i < cells.length; i++) {
      final (x, y) = cells[i];
      if (y >= g.ice) {
        Art.live(
            canvas, Offset(x * s, y * s), s, g.piece.kind.specialAt(i));
      }
    }
  }

  void _critters(Canvas canvas, Game g, double s, double t) {
    for (final c in g.critters) {
      final o = Offset(c.x * s, c.y * s);
      if (c.kind == Kind.crab) {
        canvas.save();
        if (c.dir < 0) {
          canvas.translate(o.dx * 2 + s, 0);
          canvas.scale(-1, 1);
        }
        Art.crab(canvas, o, s, t);
        canvas.restore();
      } else {
        Art.jelly(canvas, o, s, t);
      }
    }
    if (small) return;
    for (final f in view.flashes) {
      if (f.fx.kind != FxKind.eel || f.fx.x < 0) continue;
      final k = (t - f.born) / 1000;
      Art.eel(canvas, Offset((f.fx.x - 1 + k * 2) * s, f.fx.y * s), s, t);
    }
  }

  /// Buio: si vede intorno alla palombara e al pezzo che cade.
  void _dark(Canvas canvas, Game g, double s, double w, double h) {
    final area = Rect.fromLTWH(0, 0, w, h);
    canvas.saveLayer(area, Paint());
    canvas.drawRect(area, Paint()..color = const Color(0xF2010608));
    void hole(Offset c, double r) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..shader = const RadialGradient(
                  colors: [Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
                  stops: [0, .55, 1])
              .createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    hole(Offset((view.dx + .5) * s, (view.dy + .4) * s), s * 3);
    if (g.playing && !g.broken) {
      final cells = g.piece.cells;
      final cx = cells.map((c) => c.$1).reduce((a, b) => a + b) / cells.length;
      final cy = cells.map((c) => c.$2).reduce((a, b) => a + b) / cells.length;
      hole(Offset((cx + .5) * s, (cy + .5) * s), s * 2.4);
    }
    canvas.restore();
  }

  /// Corrente: strisce che scorrono di lato.
  void _flow(Canvas canvas, Game g, double s, double w, double h, double t) {
    final p = Paint()
      ..color = const Color(0x336FE3DF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 7; i++) {
      final y = (g.ice + 1 + i * 2) * s % h;
      final x = ((t * .06 * g.level.current + i * 53) % (w + s * 2)) - s;
      final xx = g.level.current > 0 ? x : w - x;
      canvas.drawLine(Offset(xx, y), Offset(xx + s * 1.4 * g.level.current, y), p);
    }
  }

  /// La piovra si affaccia da destra; il tentacolo segna una riga.
  void _octopus(Canvas canvas, Game g, double s, double w, double h, double t) {
    final r = g.tentacleRow;
    if (r >= 0) {
      final k = ((g.time - g.tentacleAt) / 1300).clamp(0.0, 1.0);
      final blink = (sin(t / 70) + 1) / 2;
      canvas.drawRect(
          Rect.fromLTWH(w - s * 2, r * s, s * 2, s),
          Paint()..color = Color.fromRGBO(226, 71, 42, .25 + .35 * blink));
      final reach = s * 2 * Curves.easeIn.transform(k);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w - reach, r * s + s * .3, reach, s * .4),
            Radius.circular(s * .2)),
        Paint()..color = const Color(0xFF7B3FA0),
      );
    }
    if (g.octopus <= 0) return;
    final cy = (g.ice + 2.2) * s + sin(t / 400) * s * .2;
    final head = Offset(w + s * .2, cy);
    canvas.drawCircle(head, s * 1.3, Paint()..color = const Color(0xFF7B3FA0));
    canvas.drawCircle(head + Offset(-s * .7, -s * .2), s * .28,
        Paint()..color = Tint.text);
    canvas.drawCircle(head + Offset(-s * .78, -s * .2), s * .13,
        Paint()..color = Tint.deep);
    if (small) return;
    for (var i = 0; i < g.octopus; i++) {
      Art.bomb(canvas, Offset(s * .2 + i * s * .7, (g.ice + .25) * s), s * .6);
    }
  }

  /// La parte del pezzo che sporge nel ghiaccio: verrà tagliata.
  void _cut(Canvas canvas, Game g, double s) {
    final fill = Paint()..color = const Color(0x55FF7D5C);
    final edge = Paint()
      ..color = Tint.coral
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final (x, y) in g.piece.cells) {
      if (y >= g.ice || y < 0) continue;
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(x * s + 2, y * s + 2, s - 4, s - 4),
          Radius.circular(s * .14));
      canvas.drawRRect(r, fill);
      canvas.drawRRect(r, edge);
    }
  }

  void _walker(Canvas canvas, Game g, double s, double t, double h) {
    final d = g.diver;
    if (!small && Store.showPath) {
      final steps = g.path();
      for (var i = 0; i < steps.length; i++) {
        final o = Offset((steps[i].x + .5) * s, (steps[i].y + .62) * s);
        final r = s * (.17 - i * .014);
        final a = (255 * (1 - i * .13)).round();
        canvas.drawCircle(o, r, Paint()..color = Tint.brass.withAlpha(a));
        canvas.drawCircle(
          o,
          r,
          Paint()
            ..color = Tint.onBrass.withAlpha(a)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
      if (d.target >= 0) {
        canvas.drawRect(Rect.fromLTWH(d.target * s, g.ice * s, s, h),
            Paint()..color = const Color(0x38FFCB45));
        // freccia in alto sulla colonna chiamata
        final cx = (d.target + .5) * s, top = (g.ice + .45) * s;
        canvas.drawPath(
            Path()
              ..moveTo(cx - s * .28, top)
              ..lineTo(cx + s * .28, top)
              ..lineTo(cx, top + s * .35)
              ..close(),
            Paint()..color = Tint.brass);
      }
    }
    final fear = g.playing && (d.y - g.ice < 3 || g.air <= 25);
    final idle = g.step(d, g.grid, g.ice).move == Move.none;
    final shake = fear ? sin(t / 28) * .05 : 0.0;
    Art.diver(canvas, s, view.dx + shake, view.dy, d.dir, t,
        idle: idle && !fear);
    if (small) return;
    if (fear) {
      Art.label(
        canvas,
        '!',
        Offset((view.dx + (view.dx > cols - 2 ? -.35 : 1.25)) * s,
            (view.dy + .2) * s),
        s * .95,
        Tint.coral,
        1,
      );
    }
    if (d.stop > 0) {
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset((view.dx + .5) * s, (view.dy + .4) * s),
          radius: s * .62,
        ),
        -pi / 2,
        2 * pi * d.stop / 5000,
        false,
        Paint()
          ..color = Tint.brass
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  void _ice(Canvas canvas, Game g, double s, double w) {
    final y = g.ice * s;
    final paint = Paint()..color = Tint.ice;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, y + s * .1), paint);
    final teeth = Path();
    for (var i = 0; i < cols * 2; i++) {
      final a = i * s / 2;
      teeth
        ..moveTo(a, y)
        ..lineTo(a + s * .25, y + s * (i % 3 == 0 ? .36 : .22))
        ..lineTo(a + s / 2, y)
        ..close();
    }
    canvas.drawPath(teeth, paint);
    final vein = Paint()..color = const Color(0xFFA8DCEC);
    for (var r = 0; r < g.ice; r++) {
      for (var x = r % 2; x < cols; x += 2) {
        canvas.drawRect(
            Rect.fromLTWH(x * s + s * .2, r * s + s * .35, s * .9, s * .1),
            vein);
      }
    }
  }

  void _flashes(Canvas canvas, Game g, double s, double w, double t) {
    for (final f in view.flashes) {
      final k = ((t - f.born) / 1000).clamp(0.0, 1.0);
      final foam = Paint()
        ..color = Tint.text.withAlpha((255 * (1 - k)).round());
      for (final r in f.fx.rows) {
        canvas.drawRect(
            Rect.fromLTWH(0, r * s + s * k / 2, w, s * (1 - k)), foam);
      }
      if (f.fx.text.isEmpty) continue;
      final bad = f.fx.kind == FxKind.lost || f.fx.kind == FxKind.attack;
      Art.label(
        canvas,
        f.fx.text,
        Offset(w / 2, max((g.ice + 1.5) * s, f.fx.y * s - s * k)),
        s * .85,
        bad ? const Color(0xFFFF9A80) : Tint.air,
        1 - k,
      );
    }
  }

  void _aim(Canvas canvas, Game g, double s, double w, double h) {
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0x8C021A21));
    final line = Paint()..color = const Color(0x66FFCB45);
    for (var x = 1; x < cols; x++) {
      canvas.drawRect(Rect.fromLTWH(x * s - .75, g.ice * s, 1.5, h), line);
    }
    Art.label(canvas, tr('Tocca dove', 'Tap where'), Offset(w / 2, h * .38),
        s * .8, Tint.brass, 1);
    Art.label(canvas, tr('deve andare', 'she should go'),
        Offset(w / 2, h * .38 + s), s * .8, Tint.brass, 1);
    Art.diver(canvas, s, view.dx, view.dy, g.diver.dir, 0, idle: true);
  }

  /// Vittoria: la palombara raggiunge il forziere e lo apre.
  void _outro(Canvas canvas, Game g, double s, double w, double h, double t) {
    final at = view.outroAt;
    if (at == null || !view.outroWin) return;
    // Prima un secondo per vederla toccare il fondale.
    final k = t - at - 1000;
    if (k < 0) return;
    final fade = (k / 700).clamp(0.0, 1.0);
    final area = Rect.fromLTWH(0, 0, w, h);
    canvas.saveLayer(area, Paint()..color = Color.fromRGBO(0, 0, 0, fade));
    canvas.drawRect(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B4E58), Color(0xFF021820)],
        ).createShader(area),
    );
    // raggi di luce dall'alto
    final ray = Paint()..color = const Color(0x14EAFAF8);
    for (final (x, spread) in const [(.2, .1), (.5, .16), (.8, .09)]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * (x - .04), 0)
          ..lineTo(w * (x + .04), 0)
          ..lineTo(w * (x + spread), h)
          ..lineTo(w * (x - spread), h)
          ..close(),
        ray,
      );
    }
    // sabbia
    final floor = h - s * 2.4;
    canvas.drawPath(
      Path()
        ..moveTo(0, floor + s * .3)
        ..quadraticBezierTo(w * .5, floor - s * .4, w, floor + s * .2)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFFB8955A),
    );
    final base = floor + s * .15;
    final cw = s * 2.6, ch = s * 1.7, cx = w * .66;
    final open = Curves.easeOutBack
        .transform(((k - 2000) / 650).clamp(0.0, 1.0))
        .clamp(0.0, 1.2);
    if (open > 0) {
      final glow = Rect.fromCircle(
          center: Offset(cx, base - ch * .7), radius: cw * 1.4 * open);
      canvas.drawCircle(
        glow.center,
        glow.width / 2,
        Paint()
          ..shader = const RadialGradient(
                  colors: [Color(0x99FFE08A), Color(0x00FFE08A)])
              .createShader(glow),
      );
    }
    Art.chest(canvas, Offset(cx, base), cw, ch, open.clamp(0.0, 1.0));
    // perle e monete
    final n = min(20, 6 + g.crates * 3);
    for (var i = 0; i < n; i++) {
      final u = ((k - 2300 - i * 85) / 1500).clamp(0.0, 1.0);
      if (u <= 0 || u >= 1) continue;
      final x = cx + sin(i * 2.3) * cw * .55 * u;
      final y = base - ch * .7 - u * h * .42 - sin(u * pi) * s * .5;
      final pearl = i.isEven;
      canvas.drawCircle(
        Offset(x, y),
        s * (pearl ? .17 : .14),
        Paint()
          ..color = (pearl ? const Color(0xFFF4FEFF) : Tint.brass)
              .withAlpha((255 * (1 - u * .7)).round()),
      );
    }
    // la palombara cammina fino al forziere
    final walk = Curves.easeInOut.transform(((k - 600) / 1400).clamp(0.0, 1.0));
    final big = s * 1.7;
    final px = s * .9 + (cx - cw / 2 - s * 1.2 - s * .9) * walk;
    Art.diver(canvas, big, px / big - .5, base / big - 1, 1, t,
        idle: walk == 0 || walk == 1);
    final tx = ((k - 2700) / 500).clamp(0.0, 1.0);
    if (tx > 0) {
      Art.label(canvas, tr('Tesoro!', 'Treasure!'), Offset(w / 2, h * .26),
          s * 1.3, Tint.brass, tx);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BoardPainter old) => true;
}
