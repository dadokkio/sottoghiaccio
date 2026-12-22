import 'i18n.dart';
import 'store.dart';

/// Un trofeo: si sblocca quando `value` arriva a `goal`.
class Trophy {
  const Trophy(this.id, this._it, this._en, this._descIt, this._descEn,
      this.goal, this.value);
  final String id;
  final String _it, _en, _descIt, _descEn;
  final int goal;
  final int Function() value;

  String get title => tr(_it, _en);
  String get desc => tr(_descIt, _descEn);
  bool get done => value() >= goal;
}

final List<Trophy> trophyList = [
  Trophy('first', 'Prima immersione', 'First dive', 'Arriva sul fondale una volta.',
      'Reach the sea floor once.', 1, () => Store.stat('wins')),
  Trophy('lines', 'Cento righe', 'A hundred lines', 'Completa 100 righe.',
      'Clear 100 lines.', 100, () => Store.stat('lines')),
  Trophy('glass', 'Rompivetri', 'Glass breaker', 'Fai rompere 100 vetri.',
      'Have 100 panes of glass broken.', 100, () => Store.stat('glass')),
  Trophy('crates', 'Cacciatrice di tesori', 'Treasure hunter',
      'Apri 50 casse.', 'Open 50 crates.', 50, () => Store.stat('crates')),
  Trophy('combos', 'Gioco di squadra', 'Teamwork',
      'Fai 25 combo tra casse e righe.', 'Make 25 crate-and-line combos.', 25,
      () => Store.stat('combos')),
  Trophy('stars30', 'Costellazione', 'Constellation', 'Raccogli 30 stelle.',
      'Collect 30 stars.', 30, () => Store.totalStars),
  Trophy('stars60', 'Cielo pieno', 'Full sky', 'Raccogli tutte le 60 stelle.',
      'Collect all 60 stars.', 60, () => Store.totalStars),
  Trophy('depth10', 'Abissale', 'Abyssal', 'Supera 10 piani nella discesa.',
      'Clear 10 floors in the descent.', 10, () => Store.bestDepth),
  Trophy('fierce', 'Spietata battuta', 'Ruthless beaten',
      'Batti l’IA Spietata nella sfida.', 'Beat the Ruthless AI.', 1,
      () => Store.stat('fierce')),
  Trophy('streak', 'Una settimana sott’acqua', 'A week underwater',
      'Gioca la sfida del giorno 7 giorni di fila.',
      'Play the daily challenge 7 days in a row.', 7,
      () => Store.stat('bestStreak')),
];

/// Sblocca i trofei raggiunti e restituisce quelli nuovi.
List<Trophy> checkTrophies() => [
      for (final t in trophyList)
        if (t.done && !Store.trophies.contains(t.id)) t,
    ]..forEach((t) => Store.unlock(t.id));
