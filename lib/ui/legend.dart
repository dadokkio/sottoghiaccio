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
      Cell.crab: (
        tr('Granchio', 'Crab'),
        tr('Cammina sulle macerie e spinge la palombara di una casella. Un pezzo posato sopra lo schiaccia.',
            'Walks on the rubble and pushes the diver one cell. A piece landing on it squashes it.'),
      ),
      Cell.jelly: (
        tr('Medusa', 'Jellyfish'),
        tr('Scende piano e sbarra la strada alla palombara. Se le arriva addosso la punge e la ferma per un po’. Un pezzo che la tocca la fa scoppiare.',
            'Sinks slowly and blocks the diver’s way. If it lands on her it stings and stops her for a while. A piece that touches it pops it.'),
      ),
      Cell.eel: (
        tr('Anguilla', 'Eel'),
        tr('Ogni tanto si mangia un blocco: può aprirle la strada o rovinarti una riga.',
            'Now and then it eats a block: it may open the way or spoil a line.'),
      ),
      Cell.current: (
        tr('Corrente', 'Current'),
        tr('Ogni due secondi e mezzo sposta di lato il pezzo che cade.',
            'Every two and a half seconds it pushes the falling piece sideways.'),
      ),
      Cell.dark: (
        tr('Buio', 'Darkness'),
        tr('Negli abissi vedi solo intorno alla lampada della palombara e al pezzo che cade.',
            'In the deep you only see around the diver’s lamp and the falling piece.'),
      ),
      Cell.bomb: (
        tr('Piovra e casse esplosive', 'Octopus and blast crates'),
        tr('Nei livelli della piovra si vince facendo scoppiare tutte le casse esplosive: ci passa la palombara oppure completi la loro riga. Il tentacolo segna una riga in rosso e poco dopo la riempie da destra.',
            'In octopus levels you win by blowing up every blast crate: the diver walks into it or you clear its row. The tentacle marks a row in red and soon after fills it from the right.'),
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
