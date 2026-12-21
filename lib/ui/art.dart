import 'dart:math';

import 'package:flutter/material.dart';

import '../core/game.dart';
import '../core/levels.dart';
import 'style.dart';

/// Disegni di caselle e palombara. `s` è il lato della casella.
abstract final class Art {
  static void _box(Canvas c, Color col, double x, double y, double w, double h,
      double r) {
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      Paint()..color = col,
    );
  }

  static void _line(Canvas c, Color col, double width, Offset o, double s,
      List<(double, double)> pts) {
    final p = Path();
    for (var i = 0; i < pts.length; i++) {
      final (u, v) = pts[i];
      if (i == 0) {
        p.moveTo(o.dx + u * s, o.dy + v * s);
      } else {
        p.lineTo(o.dx + u * s, o.dy + v * s);
      }
    }
    c.drawPath(
      p,
      Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  static void _dot(Canvas c, Color col, Offset o, double s, double u, double v,
      double r) {
    c.drawCircle(
        Offset(o.dx + u * s, o.dy + v * s), r * s, Paint()..color = col);
  }

  static void _stone(Canvas c, Offset o, double s, Color col, Color lit,
      Color dark, bool cracked) {
    _box(c, dark, o.dx + .5, o.dy + .5, s - 1, s - 1, s * .16);
    _box(c, col, o.dx + .5, o.dy + .5, s - 1, s * .84, s * .16);
    _box(c, lit, o.dx + s * .14, o.dy + s * .1, s * .5, s * .09, s * .04);
    if (cracked) {
      _line(c, dark, .05, o, s, const [(.62, .3), (.48, .5), (.66, .68)]);
    }
  }

  static void cell(Canvas c, Offset o, double s, int type, int seed) {
    switch (type) {
      case Cell.rock:
        _stone(c, o, s, const Color(0xFF6F9290), const Color(0xFF93B3B0),
            const Color(0xFF3F5F61), seed % 3 == 0);
      case Cell.rubble:
        _stone(c, o, s, const Color(0xFFA9BDB4), const Color(0xFFCFDCD4),
            const Color(0xFF6A8580), seed % 3 == 0);
      default:
        special(c, o, s, type);
    }
  }

  static void special(Canvas c, Offset o, double s, int type) {
    const shine = Color(0xFFF4FEFF);
    const pink = Color(0xFFFF6FAE);
    switch (type) {
      case Cell.glass:
        _box(c, const Color(0xB09FE9F2), o.dx + 1, o.dy + 1, s - 2, s - 2,
            s * .1);
        _line(c, shine, .08, o, s, const [(.2, .5), (.5, .2)]);
        _line(c, shine, .08, o, s, const [(.22, .75), (.4, .57)]);
        _line(c, const Color(0xFF1F7C8C), .05, o, s,
            const [(.55, .95), (.62, .7), (.5, .55), (.8, .35), (.95, .4)]);
      case Cell.coral:
        _box(c, const Color(0xFF5B2350), o.dx + .5, o.dy + .5, s - 1, s - 1,
            s * .16);
        _line(c, pink, .15, o, s, const [(.5, .9), (.5, .2)]);
        _line(c, pink, .13, o, s, const [(.5, .65), (.22, .5), (.22, .25)]);
        _line(c, pink, .13, o, s, const [(.5, .75), (.78, .55), (.78, .3)]);
      case Cell.bubble:
        _dot(c, const Color(0x40C9FBFF), o, s, .5, .5, .41);
        c.drawCircle(
          Offset(o.dx + s / 2, o.dy + s / 2),
          s * .41,
          Paint()
            ..color = shine
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * .07,
        );
        _line(c, shine, .1, o, s, const [(.5, .72), (.5, .32)]);
        _line(c, shine, .1, o, s, const [(.33, .47), (.5, .3), (.67, .47)]);
      case Cell.air || Cell.heat || Cell.pick:
        _box(c, const Color(0xFF5A3410), o.dx + .5, o.dy + .5, s - 1, s - 1,
            s * .1);
        _box(c, const Color(0xFFC98A3C), o.dx + s * .08, o.dy + s * .08,
            s * .84, s * .78, s * .06);
        _dot(c, const Color(0xFFFFF6E0), o, s, .5, .47, .32);
        if (type == Cell.air) {
          const teal = Color(0xFF0D8A96);
          _dot(c, teal, o, s, .42, .52, .13);
          _dot(c, teal, o, s, .61, .38, .09);
          _dot(c, teal, o, s, .62, .6, .06);
        } else if (type == Cell.heat) {
          final p = Path()
            ..moveTo(o.dx + s * .5, o.dy + s * .2)
            ..quadraticBezierTo(
                o.dx + s * .78, o.dy + s * .5, o.dx + s * .6, o.dy + s * .7)
            ..lineTo(o.dx + s * .4, o.dy + s * .7)
            ..quadraticBezierTo(
                o.dx + s * .24, o.dy + s * .48, o.dx + s * .5, o.dy + s * .2)
            ..close();
          c.drawPath(p, Paint()..color = const Color(0xFFE2472A));
        } else {
          _line(c, Tint.onBrass, .08, o, s, const [(.36, .68), (.6, .36)]);
          _line(c, const Color(0xFF4A6A70), .1, o, s,
              const [(.4, .27), (.6, .34), (.7, .54)]);
        }
    }
  }

  /// Quadretto del pezzo che sta cadendo.
  static void live(Canvas c, Offset o, double s, int type) {
    if (type == 0) {
      _stone(c, o, s, Tint.coral, const Color(0xFFFFB8A3),
          const Color(0xFFB8452A), false);
      return;
    }
    special(c, o, s, type);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o.dx + s * .06, o.dy + s * .06, s * .88, s * .88),
        Radius.circular(s * .14),
      ),
      Paint()
        ..color = Tint.coral
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .1,
    );
  }

  /// `x`, `y` in caselle, anche frazionari. `t` in millisecondi.
  static void diver(Canvas c, double s, double x, double y, int dir, double t,
      {required bool idle}) {
    final b = idle ? 0.0 : sin(t / 110) * s * .1;
    c.save();
    c.translate((x + .5) * s, (y + 1) * s);
    c.scale(dir.toDouble(), 1);
    const boot = Color(0xFF7A4B12);
    _box(c, boot, -s * .24 + b, -s * .13, s * .2, s * .13, s * .04);
    _box(c, boot, s * .05 - b, -s * .13, s * .2, s * .13, s * .04);
    _box(c, const Color(0xFF4B8F97), -s * .42, -s * .5, s * .2, s * .36,
        s * .07);
    _box(c, const Color(0xFFF3EAD2), -s * .26, -s * .46, s * .52, s * .36,
        s * .13);
    _dot(c, Tint.brass, Offset.zero, s, 0, -.6, .34);
    _box(c, const Color(0xFFD99A1C), -s * .26, -s * .36, s * .52, s * .08,
        s * .04);
    _dot(c, const Color(0xFF0B4753), Offset.zero, s, .09, -.62, .2);
    _dot(c, Tint.text, Offset.zero, s, .04, -.62, .045);
    _dot(c, Tint.text, Offset.zero, s, .18, -.62, .045);
    c.restore();
  }

  /// Forziere. `base` è il centro del lato inferiore, `open` va da 0 a 1.
  static void chest(Canvas c, Offset base, double w, double h, double open) {
    final bodyH = h * .6, lidH = h * .4;
    final body = Rect.fromLTWH(base.dx - w / 2, base.dy - bodyH, w, bodyH);
    // ombra
    c.drawOval(
        Rect.fromCenter(center: base, width: w * 1.25, height: h * .18),
        Paint()..color = const Color(0x55000000));
    if (open > 0) {
      // monete dentro
      c.drawOval(
        Rect.fromCenter(
            center: Offset(base.dx, body.top),
            width: w * .86,
            height: h * .22 * open),
        Paint()..color = Tint.brass,
      );
    }
    _box(c, const Color(0xFF5A3410), body.left, body.top, w, bodyH, w * .06);
    _box(c, const Color(0xFF8A561A), body.left + w * .04, body.top + bodyH * .1,
        w * .92, bodyH * .8, w * .04);
    for (final u in const [.16, .76]) {
      _box(c, Tint.brass, body.left + w * u, body.top, w * .08, bodyH, 2);
    }
    _box(c, Tint.brass, base.dx - w * .07, body.top + bodyH * .12, w * .14,
        bodyH * .34, w * .03);
    _dot(c, const Color(0xFF3A2700), Offset(base.dx, body.top + bodyH * .26),
        1, 0, 0, w * .025);
    // coperchio: si alza e si inclina all'indietro
    final lift = open * h * .32;
    final lh = lidH * (1 - .6 * open);
    final top = body.top - lift - lh;
    final lid = Path()
      ..moveTo(body.left - w * .02, body.top - lift)
      ..lineTo(body.left - w * .02, top + lh * .45)
      ..quadraticBezierTo(base.dx, top - lh * .45, body.right + w * .02,
          top + lh * .45)
      ..lineTo(body.right + w * .02, body.top - lift)
      ..close();
    c.drawPath(lid, Paint()..color = const Color(0xFF6B4214));
    for (final u in const [.16, .76]) {
      _box(c, Tint.brass, body.left + w * u, top, w * .08, lh + 1, 2);
    }
  }

  static void label(Canvas c, String text, Offset center, double size,
      Color color, double opacity) {
    TextPainter build(Paint? stroke) => TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w900,
              color: stroke == null
                  ? color.withAlpha((255 * opacity).round())
                  : null,
              foreground: stroke,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
    final edge = build(Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..color = Tint.deep.withAlpha((255 * opacity).round()));
    final fill = build(null);
    final o = center - Offset(fill.width / 2, fill.height / 2);
    edge.paint(c, o);
    fill.paint(c, o);
  }
}

/// Anteprima di un pezzo (prossimi e riserva).
class PiecePainter extends CustomPainter {
  const PiecePainter(this.kind);
  final PieceKind? kind;

  @override
  void paint(Canvas canvas, Size size) {
    final k = kind;
    if (k == null) return;
    final cells = shapes[k.shape].cells;
    final xs = cells.map((c) => c.$1), ys = cells.map((c) => c.$2);
    final x0 = xs.reduce(min), y0 = ys.reduce(min);
    final w = xs.reduce(max) - x0 + 1, h = ys.reduce(max) - y0 + 1;
    final s = min(17.0, min(size.width / 4, size.height / 2));
    final o = Offset((size.width - w * s) / 2, (size.height - h * s) / 2);
    for (var i = 0; i < cells.length; i++) {
      final (x, y) = cells[i];
      Art.live(canvas, o + Offset((x - x0) * s, (y - y0) * s), s,
          k.specialAt(i));
    }
  }

  @override
  bool shouldRepaint(PiecePainter old) => old.kind != kind;
}

class SpecialPainter extends CustomPainter {
  const SpecialPainter(this.type);
  final int type;

  @override
  void paint(Canvas canvas, Size size) =>
      Art.special(canvas, Offset.zero, size.width, type);

  @override
  bool shouldRepaint(SpecialPainter old) => old.type != type;
}
