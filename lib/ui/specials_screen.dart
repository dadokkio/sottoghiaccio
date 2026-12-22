import 'package:flutter/material.dart';

import '../core/perks.dart';
import '../i18n.dart';
import 'art.dart';
import 'legend.dart';
import 'style.dart';

/// Guida: blocchi speciali, segnali e potenziamenti.
class SpecialsScreen extends StatelessWidget {
  const SpecialsScreen({super.key});

  static const _head =
      TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.2);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(tr('Blocchi speciali', 'Special blocks')),
          backgroundColor: Tint.sea,
        ),
        body: SeaBackground(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    tr('Quasi tutti funzionano solo se la palombara ci arriva: le casse le apre lei, il vetro lo rompe lei. Possono stare nel campo o dentro i pezzi che cadono, con il bordo arancione.',
                        'Almost all of them work only when the diver reaches them: she opens the crates, she breaks the glass. They can sit on the board or inside falling pieces, with an orange edge.'),
                    style: bodyStyle,
                  ),
                  const SizedBox(height: 8),
                  for (final e in specialInfo.entries)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Tint.deep,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CustomPaint(
                              size: const Size.square(64),
                              painter: SpecialPainter(e.key)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.value.$1,
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900)),
                                const SizedBox(height: 4),
                                Text(e.value.$2, style: bodyStyle),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 28),
                  Text(tr('Il ghiaccio', 'The ice'), style: _head),
                  const SizedBox(height: 6),
                  Text(
                    tr('Scende di un gradino ogni pochi pezzi e risale di uno con due righe insieme. Un pezzo può sporgere dentro il ghiaccio, ma quando lo posi la parte che sporge viene tagliata: la vedi in trasparenza. Se un pezzo non ha spazio per entrare, si distrugge. Si perde solo se il ghiaccio arriva alla palombara.',
                        'It comes down one step every few pieces and goes back up one with two lines at once. A piece may stick into the ice, but when it lands the part inside is cut off: you see it see-through. If a piece has no room to enter, it is destroyed. You only lose if the ice reaches the diver.'),
                    style: bodyStyle,
                  ),
                  const SizedBox(height: 28),
                  Text(tr('Segnali', 'Signals'), style: _head),
                  const SizedBox(height: 6),
                  Text(
                    tr('Fermati la blocca per 5 secondi. Vieni qui: tocca il pulsante, il gioco si ferma, poi tocca la colonna dove deve andare; la freccia gialla la segna finché non arriva. Ne hai 4 per livello; ogni cassa aperta e ogni combo da due righe ne ridanno uno.',
                        'Stop holds her for 5 seconds. Come here: tap the button, the game pauses, then tap the column she should go to; a yellow arrow marks it until she gets there. You get 4 per level; every crate opened and every two-line combo gives one back.'),
                    style: bodyStyle,
                  ),
                  const SizedBox(height: 28),
                  Text(tr('Combo e stelle', 'Combos and stars'), style: _head),
                  const SizedBox(height: 6),
                  Text(
                    tr('Se la palombara apre una cassa e tu completi una riga a pochi istanti di distanza, è una combo: un segnale e 10 di ossigeno in più. Ogni livello dell’avventura ha tre stelle: arrivare sul fondale, prendere il tesoro del campo e arrivarci entro un certo numero di pezzi.',
                        'If the diver opens a crate and you clear a line within moments of each other, it’s a combo: one more signal and 10 oxygen. Every adventure level has three stars: reach the sea floor, take the board’s treasure, and get there within a set number of pieces.'),
                    style: bodyStyle,
                  ),
                  const SizedBox(height: 28),
                  Text(tr('Potenziamenti della discesa', 'Descent upgrades'),
                      style: _head),
                  const SizedBox(height: 6),
                  for (final p in Perk.values)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(
                              text: '${p.label}: ',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          TextSpan(text: p.text),
                        ]),
                        style: bodyStyle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}
