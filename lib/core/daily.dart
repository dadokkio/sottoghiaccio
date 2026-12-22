import 'dart:math';

import 'floors.dart';
import 'levels.dart';

/// La sfida del giorno: lo stesso piano per tutti, generato dalla data.
class Daily {
  Daily(this.date);
  final DateTime date;

  static Daily today() {
    final n = DateTime.now();
    return Daily(DateTime(n.year, n.month, n.day));
  }

  int get seed => date.year * 10000 + date.month * 100 + date.day;
  String get key => '$seed';
  int get depth => 3 + seed % 6;
  String get label =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

  Level? _level;
  Level get level => _level ??= makeFloor(depth, Random(seed));
}

/// Com'è andata la sfida del giorno.
class DailyResult {
  const DailyResult(
      {required this.won,
      required this.pieces,
      required this.crates,
      required this.seconds,
      required this.depth});
  final bool won;
  final int pieces, crates, seconds;

  /// Quanto è scesa, da 0 a 1.
  final double depth;

  String encode() => [won ? 1 : 0, pieces, crates, seconds, depth].join('|');

  static DailyResult? decode(String? s) {
    final p = s?.split('|');
    if (p == null || p.length != 5) return null;
    return DailyResult(
      won: p[0] == '1',
      pieces: int.tryParse(p[1]) ?? 0,
      crates: int.tryParse(p[2]) ?? 0,
      seconds: int.tryParse(p[3]) ?? 0,
      depth: double.tryParse(p[4]) ?? 0,
    );
  }

  /// Testo da incollare in chat.
  String share(String day, String Function(String, String) tr) {
    final filled = won ? 10 : (depth * 10).floor().clamp(0, 9);
    final bar = '🟨' * filled + '⬛' * (10 - filled) + (won ? ' 💎' : ' 🧊');
    final time = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return [
      tr('Sottoghiaccio · sfida del $day', 'Sottoghiaccio · daily $day'),
      bar,
      won
          ? tr('Fondale in $pieces pezzi · $crates casse · $time',
              'Sea floor in $pieces pieces · $crates crates · $time')
          : tr('Presa dal ghiaccio · $crates casse · $time',
              'Caught by the ice · $crates crates · $time'),
    ].join('\n');
  }
}
