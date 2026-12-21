import 'package:flutter/material.dart';

import '../core/levels.dart';
import '../i18n.dart';
import 'art.dart';
import 'style.dart';

Map<int, (String, String)> get specialInfo => {
      Cell.glass: (
        tr('Vetro', 'Glass'),
        tr('Si rompe quando lei ci sale sopra: è il suo modo di scavare senza fare righe.',
            'Breaks when she steps on it: her way of digging without clearing lines.'),
      ),
      Cell.air: (
        tr('Cassa d’aria', 'Air crate'),
        tr('La apre solo lei, passandoci: +30 ossigeno e un segnale. Se cancelli la riga, la cassa è persa.',
            'Only she can open it, by walking into it: +30 oxygen and a signal. Clear its line and the crate is lost.'),
      ),
      Cell.heat: (
        tr('Cassa calda', 'Heat crate'),
        tr('Fa risalire il ghiaccio di due gradini, più un segnale.',
            'Pushes the ice back up two steps, plus a signal.'),
      ),
      Cell.pick: (
        tr('Cassa col piccone', 'Pickaxe crate'),
        tr('Rompe i due blocchi sotto di lei, più un segnale.',
            'Breaks the two blocks under her, plus a signal.'),
      ),
      Cell.bubble: (
        tr('Bolla', 'Bubble'),
        tr('La solleva di tre caselle e la sposta di lato: utile per uscire da una buca, rischiosa vicino al ghiaccio.',
            'Lifts her three cells and moves her sideways: handy to escape a pit, risky near the ice.'),
      ),
      Cell.coral: (
        tr('Corallo', 'Coral'),
        tr('Si allarga ogni 4 pezzi. Toglilo con una riga prima che chiuda i passaggi.',
            'Spreads every 4 pieces. Clear it with a line before it blocks the way.'),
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
