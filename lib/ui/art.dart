import 'dart:math';

import 'package:flutter/material.dart';

import '../core/game.dart';
import '../core/levels.dart';
import 'cosmetics.dart';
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

  static void bomb(Canvas c, Offset o, double s) {
    _box(c, const Color(0xFF5A1A10), o.dx + .5, o.dy + .5, s - 1, s - 1, s * .1);
    _box(c, const Color(0xFFB8452A), o.dx + s * .08, o.dy + s * .08, s * .84,
        s * .78, s * .06);
    _dot(c, const Color(0xFF1B1B1B), o, s, .5, .55, .27);
    _dot(c, const Color(0xFF555555), o, s, .42, .47, .07);
    _line(c, Tint.brass, .07, o, s, const [(.6, .32), (.72, .18)]);
    _dot(c, const Color(0xFFFFE08A), o, s, .76, .15, .08);
  }

  static void crab(Canvas c, Offset o, double s, double t) {
    final leg = sin(t / 90) * s * .04;
    const shell = Color(0xFFE2472A), dark = Color(0xFF8A2416);
    for (final side in const [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        _line(c, dark, .06, o, s, [
          (.5 + side * (.18 + i * .06), .7),
          (.5 + side * (.36 + i * .05), .92 + (i.isEven ? leg / s : -leg / s)),
        ]);
      }
      _line(c, shell, .1, o, s, [(.5 + side * .25, .55), (.5 + side * .42, .35)]);
      _dot(c, shell, o, s, .5 + side * .43, .3, .1);
    }
    c.drawOval(
        Rect.fromLTWH(o.dx + s * .2, o.dy + s * .45, s * .6, s * .35),
        Paint()..color = shell);
    _dot(c, Tint.text, o, s, .42, .48, .05);
    _dot(c, Tint.text, o, s, .58, .48, .05);
    _dot(c, Tint.deep, o, s, .42, .48, .025);
    _dot(c, Tint.deep, o, s, .58, .48, .025);
  }

  static void jelly(Canvas c, Offset o, double s, double t) {
    final w = sin(t / 160) * .05;
    const body = Color(0xCCFF8FB8), line = Color(0xAAFFB8D8);
    for (var i = 0; i < 4; i++) {
      final x = .3 + i * .13;
      _line(c, line, .05, o, s, [(x, .55), (x + w, .75), (x - w, .95)]);
    }
    c.drawPath(
      Path()
        ..moveTo(o.dx + s * .15, o.dy + s * .58)
        ..quadraticBezierTo(
            o.dx + s * .5, o.dy - s * .05, o.dx + s * .85, o.dy + s * .58)
        ..close(),
      Paint()..color = body,
    );
    _dot(c, const Color(0x88FFFFFF), o, s, .38, .32, .07);
  }

  static void eel(Canvas c, Offset o, double s, double t) {
    final p = Path();
    for (var i = 0; i <= 12; i++) {
      final u = i / 12;
      final x = o.dx - s * .3 + u * s * 1.6, y = o.dy + s * (.5 + sin(u * 9 + t / 80) * .12);
      i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    c.drawPath(
        p,
        Paint()
          ..color = const Color(0xFF6B8F3A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .2
          ..strokeCap = StrokeCap.round);
    _dot(c, const Color(0xFFFFE08A), o, s, 1.2, .45, .05);
  }

  static void special(Canvas c, Offset o, double s, int type) {
    const shine = Color(0xFFF4FEFF);
    const pink = Color(0xFFFF6FAE);
    switch (type) {
      case Cell.bomb:
        bomb(c, o, s);
      case Cell.crab:
        crab(c, o, s, 0);
      case Cell.jelly:
        jelly(c, o, s, 0);
      case Cell.eel:
        c.save();
        c.clipRect(Rect.fromLTWH(o.dx, o.dy, s, s));
        eel(c, o + Offset(-s * .1, 0), s * .8, 0);
        c.restore();
      case Cell.current:
        for (var i = 0; i < 3; i++) {
          _line(c, const Color(0xFF6FE3DF), .07, o, s,
              [(.1, .3 + i * .2), (.55, .3 + i * .2), (.45, .2 + i * .2)]);
          _line(c, const Color(0xFF6FE3DF), .07, o, s,
              [(.55, .3 + i * .2), (.85, .3 + i * .2)]);
        }
      case Cell.dark:
        _box(c, const Color(0xFF02080B), o.dx, o.dy, s, s, s * .12);
        c.drawCircle(
          Offset(o.dx + s * .5, o.dy + s * .5),
          s * .3,
          Paint()
            ..shader = const RadialGradient(
                    colors: [Color(0xFFFFE08A), Color(0x00FFE08A)])
                .createShader(Rect.fromCircle(
                    center: Offset(o.dx + s * .5, o.dy + s * .5),
                    radius: s * .3)),
        );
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
      {required bool idle, Suit? suit}) {
    final k = suit ?? currentSuit;
    final b = idle ? 0.0 : sin(t / 110) * s * .1;
    c.save();
    c.translate((x + .5) * s, (y + 1) * s);
    c.scale(dir.toDouble(), 1);
    final boot = k.boot;
    _box(c, boot, -s * .24 + b, -s * .13, s * .2, s * .13, s * .04);
    _box(c, boot, s * .05 - b, -s * .13, s * .2, s * .13, s * .04);
    _box(c, k.tank, -s * .42, -s * .5, s * .2, s * .36,
        s * .07);
    _box(c, k.body, -s * .26, -s * .46, s * .52, s * .36,
        s * .13);
    _dot(c, k.helmet, Offset.zero, s, 0, -.6, .34);
    _box(c, k.band, -s * .26, -s * .36, s * .52, s * .08,
        s * .04);
    _dot(c, k.visor, Offset.zero, s, .09, -.62, .2);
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
    final s = min(15.0, min(size.width / 4, size.height / 3));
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
