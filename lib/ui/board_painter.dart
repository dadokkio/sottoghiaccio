import 'dart:math';

import 'package:flutter/material.dart';

import '../core/game.dart';
import '../store.dart';
import 'art.dart';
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

  void snap() {
    dx = game.diver.x.toDouble();
    dy = game.diver.y.toDouble();
    flashes = [];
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
    canvas.drawRect(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E6470), Color(0xFF042730)],
        ).createShader(area),
    );
    final city = Paint()..color = const Color(0xFF0A4A55);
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

    if (g.playing) _falling(canvas, g, s);
    _walker(canvas, g, s, t, h);
    _ice(canvas, g, s, w);
    if (!small) _flashes(canvas, g, s, w, t);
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

  @override
  bool shouldRepaint(BoardPainter old) => true;
}
