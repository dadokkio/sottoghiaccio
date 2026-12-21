import 'dart:math';

/// Potenziamenti della discesa.
enum Perk {
  crates('Casse doppie',
      'Le casse d’aria danno +60, quelle calde alzano il ghiaccio di 4 gradini, il piccone rompe 4 blocchi.', 1),
  signal('Segnale in più',
      'Ogni piano parti con un segnale in più, e ne puoi tenere uno in più.', 3),
  chain('Vetro a catena',
      'Quando lei rompe un vetro, si rompono anche quelli attaccati sulla stessa riga.', 1),
  tank('Bombola grande', 'L’ossigeno cala il 20% più piano.', 3),
  slowIce('Ghiaccio lento', 'Il ghiaccio scende un pezzo più tardi.', 3),
  lungs('Righe ossigenate', 'Le righe ridanno il 50% di ossigeno in più.', 3),
  undo('Annulla extra', 'Un Annulla in più su ogni piano.', 3);

  const Perk(this.label, this.text, this.max);
  final String label;
  final String text;

  /// Quante volte si può prendere.
  final int max;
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
