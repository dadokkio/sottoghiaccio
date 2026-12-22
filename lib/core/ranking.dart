import 'daily.dart';

/// Una riga di classifica, come arriva dal database.
class RankEntry {
  const RankEntry({
    required this.uid,
    required this.name,
    required this.score,
    this.won = false,
    this.pieces = 0,
    this.seconds = 0,
    this.depth = 0,
  });
  final String uid, name;
  final int score;
  final bool won;
  final int pieces, seconds;

  /// Sfida: quanto è scesa (0–100). Discesa: piani superati.
  final int depth;

  /// Legge una riga; null se è rovinata.
  static RankEntry? parse(String? uid, Object? v) {
    if (uid == null || v is! Map) return null;
    final score = v['score'];
    if (score is! num) return null;
    final name = '${v['name'] ?? ''}'.trim();
    int n(String k) => (v[k] is num) ? (v[k] as num).toInt() : 0;
    return RankEntry(
      uid: uid,
      name: name.isEmpty ? '?' : cleanName(name),
      score: score.toInt(),
      won: v['won'] == true,
      pieces: n('pieces'),
      seconds: n('seconds'),
      depth: n('depth'),
    );
  }
}

/// Punteggio della sfida del giorno: chi arriva al fondale sta sempre sopra
/// chi viene presa; tra chi vince contano meno pezzi, poi meno tempo; tra
/// chi perde conta quanto è scesa.
int dailyScore(DailyResult r) {
  if (r.won) {
    return 2000000 - r.pieces.clamp(0, 999) * 1000 - r.seconds.clamp(0, 999);
  }
  return (r.depth.clamp(0.0, 1.0) * 1000).round();
}

/// Ordina dal migliore al peggiore; a pari punti chi c'era prima resta sopra.
List<RankEntry> ranked(Iterable<RankEntry> rows) =>
    [...rows]..sort((a, b) => b.score.compareTo(a.score));

/// Nome mostrabile: spazi compattati, niente caratteri di controllo, al
/// massimo 16 caratteri.
String cleanName(String s) {
  final t = s
      .replaceAll(RegExp(r'[\u0000-\u001f\u007f]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return t.length > 16 ? t.substring(0, 16).trim() : t;
}

/// Posizione (da 1) di [uid] in una lista ordinata, o null.
int? placeOf(List<RankEntry> rows, String uid) {
  final i = rows.indexWhere((e) => e.uid == uid);
  return i < 0 ? null : i + 1;
}
