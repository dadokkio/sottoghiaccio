import 'package:flutter/material.dart';

abstract final class Tint {
  static const sea = Color(0xFF0C5A63);
  static const deep = Color(0xFF03222B);
  static const panel = Color(0xFF0F5964);
  static const text = Color(0xFFEAFAF8);
  static const soft = Color(0xFFA9D3D2);
  static const coral = Color(0xFFFF7D5C);
  static const onCoral = Color(0xFF3D0F02);
  static const brass = Color(0xFFFFCB45);
  static const onBrass = Color(0xFF3A2700);
  static const ice = Color(0xFFD9F4FB);
  static const onIce = Color(0xFF0A3D49);
  static const air = Color(0xFF6FE3DF);
}

const titleStyle = TextStyle(
  fontSize: 40,
  height: 1.05,
  fontWeight: FontWeight.w900,
  color: Tint.text,
);
const bodyStyle = TextStyle(fontSize: 16, height: 1.4, color: Tint.text);

class SeaBackground extends StatelessWidget {
  const SeaBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Tint.sea, Tint.deep],
          ),
        ),
        child: child,
      );
}

/// Pulsante pieno a tutta larghezza.
class BigButton extends StatelessWidget {
  const BigButton(
    this.label, {
    super.key,
    required this.onTap,
    this.color = Tint.coral,
    this.ink = Tint.onCoral,
  });
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: ink,
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          onPressed: onTap,
          child: Text(label, textAlign: TextAlign.center),
        ),
      );
}
