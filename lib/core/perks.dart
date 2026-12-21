import 'dart:math';

import '../i18n.dart';

/// Potenziamenti della discesa.
enum Perk {
  crates('Casse doppie', 'Double crates',
      'Le casse d’aria danno +60, quelle calde alzano il ghiaccio di 4 gradini, il piccone rompe 4 blocchi.',
      'Air crates give +60, heat crates push the ice up 4 steps, the pickaxe breaks 4 blocks.', 1),
  signal('Segnale in più', 'Extra signal',
      'Ogni piano parti con un segnale in più, e ne puoi tenere uno in più.',
      'Start every floor with one more signal, and hold one more.', 3),
  chain('Vetro a catena', 'Chain glass',
      'Quando lei rompe un vetro, si rompono anche quelli attaccati sulla stessa riga.',
      'When she breaks glass, the glass next to it on the same row breaks too.', 1),
  tank('Bombola grande', 'Big tank', 'L’ossigeno cala il 20% più piano.',
      'Oxygen runs out 20% slower.', 3),
  slowIce('Ghiaccio lento', 'Slow ice', 'Il ghiaccio scende un pezzo più tardi.',
      'The ice comes down one piece later.', 3),
  lungs('Righe ossigenate', 'Airy lines',
      'Le righe ridanno il 50% di ossigeno in più.',
      'Lines give back 50% more oxygen.', 3),
  undo('Annulla extra', 'Extra undo', 'Un Annulla in più su ogni piano.',
      'One more Undo on every floor.', 3);

  const Perk(this._it, this._en, this._textIt, this._textEn, this.max);
  final String _it, _en, _textIt, _textEn;

  /// Quante volte si può prendere.
  final int max;

  String get label => tr(_it, _en);
  String get text => tr(_textIt, _textEn);
}

class Perks {
  final Map<Perk, int> counts = {};

  int operator [](Perk p) => counts[p] ?? 0;
  void add(Perk p) => counts[p] = this[p] + 1;
  bool get isEmpty => counts.isEmpty;

  String get summary => [
        for (final e in counts.entries)
          e.value > 1 ? '${e.key.label} ×${e.value}' : e.key.label,
      ].join(', ');

  /// Tre potenziamenti a caso tra quelli non ancora al massimo.
  List<Perk> offer(Random rnd) {
    final open = [
      for (final p in Perk.values)
        if (this[p] < p.max) p,
    ]..shuffle(rnd);
    return open.take(3).toList();
  }
}
