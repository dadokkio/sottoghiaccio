import 'package:flutter/material.dart';

import '../core/levels.dart';
import 'art.dart';
import 'style.dart';

const Map<int, (String, String)> specialInfo = {
  Cell.glass: (
    'Vetro',
    'Si rompe quando lei ci sale sopra: è il suo modo di scavare senza fare righe.'
  ),
  Cell.air: (
    'Cassa d’aria',
    'La apre solo lei, passandoci: +30 ossigeno e un segnale. Se cancelli la riga, la cassa è persa.'
  ),
  Cell.heat: (
    'Cassa calda',
    'Fa risalire il ghiaccio di due gradini, più un segnale.'
  ),
  Cell.pick: (
    'Cassa col piccone',
    'Rompe i due blocchi sotto di lei, più un segnale.'
  ),
  Cell.bubble: (
    'Bolla',
    'La solleva di tre caselle e la sposta di lato: utile per uscire da una buca, rischiosa vicino al ghiaccio.'
  ),
  Cell.coral: (
    'Corallo',
    'Si allarga ogni 4 pezzi. Toglilo con una riga prima che chiuda i passaggi.'
  ),
};

class Legend extends StatelessWidget {
  const Legend(this.types, {super.key});
  final Iterable<int> types;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final t in types)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomPaint(
                      size: const Size.square(44), painter: SpecialPainter(t)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: '${specialInfo[t]!.$1}\n',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        TextSpan(text: specialInfo[t]!.$2),
                      ]),
                      style: bodyStyle,
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
}
