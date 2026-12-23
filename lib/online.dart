import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import 'core/daily.dart';
import 'core/game.dart';
import 'core/levels.dart';
import 'core/ranking.dart';
import 'store.dart';

/// Configurazione del progetto Firebase "sottoghiaccio".
const _options = FirebaseOptions(
  apiKey: 'AIzaSyC31IY4N40a26GV7_U0UjWvLO3nMbl_w4Q',
  appId: '1:539529847093:android:3a45a89c11cb9615706c7c',
  messagingSenderId: '539529847093',
  projectId: 'sottoghiaccio',
  storageBucket: 'sottoghiaccio.firebasestorage.app',
  databaseURL:
      'https://sottoghiaccio-default-rtdb.europe-west1.firebasedatabase.app',
);

/// Livelli adatti al versus: niente piovra.
List<int> get versusLevels => [
      for (var i = 2; i < levels.length; i++)
        if (!levels[i].boss) i,
    ];

class Online {
  static DatabaseReference get db => FirebaseDatabase.instance.ref();
  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  /// Accesso anonimo. Restituisce un messaggio d'errore, o null se va bene.
  static Future<String?> connect() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: _options);
      }
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
      return null;
    } catch (e) {
      debugPrint('Online non disponibile: $e');
      return '$e';
    }
  }

  static String _code(Random r) {
    const abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return [for (var i = 0; i < 5; i++) abc[r.nextInt(abc.length)]].join();
  }

  static Map<String, Object?> _room(String host, String hostName) {
    final r = Random();
    final lv = versusLevels;
    return {
      'host': host,
      'hostName': hostName,
      'seed': r.nextInt(1 << 30),
      'level': lv[r.nextInt(lv.length)],
      'at': ServerValue.timestamp,
    };
  }

  /// Crea una stanza da far aprire a un'amica con il codice.
  static Future<String> createRoom(String name) async {
    final code = _code(Random());
    await db.child('rooms/$code').set(_room(uid, name));
    return code;
  }

  /// Toglie una stanza creata e mai cominciata (l'host ha annullato).
  static Future<void> dropRoom(String code) async {
    try {
      await db.child('rooms/$code').remove();
    } catch (_) {}
  }

  /// Entra in una stanza. Errore come testo, o null.
  static Future<String?> joinRoom(String code, String name) async {
    final snap = await db.child('rooms/$code').get();
    if (!snap.exists) return 'missing';
    final v = Map<String, Object?>.from(snap.value as Map);
    final guest = v['guest'];
    if (v['host'] == uid) return 'self';
    if (guest != null && guest != uid) return 'full';
    await db.child('rooms/$code').update({'guest': uid, 'guestName': name});
    return null;
  }

  /// Partita veloce: prende chi aspetta da più tempo, oppure si mette in coda.
  /// Il codice della stanza arriva nel futuro restituito.
  static Future<String> quickMatch(String name) async {
    final q = await db.child('queue').orderByChild('at').limitToFirst(10).get();
    for (final c in q.children) {
      final other = c.key;
      if (other == null || other == uid) continue;
      final v = c.value;
      if (v is! Map) continue;
      final otherName = '${v['name'] ?? '?'}';
      await db.child('queue/$other').remove();
      final code = _code(Random());
      await db.child('rooms/$code').set({
        ..._room(uid, name),
        'guest': other,
        'guestName': otherName,
      });
      await db.child('users/$other/room').set(code);
      // Se l'altra non risponde entro poco, si torna a cercare.
      if (await _waitReady(code, other, const Duration(seconds: 8))) return code;
      await db.child('rooms/$code').remove();
    }
    final me = db.child('queue/$uid');
    await me.set({'name': name, 'at': ServerValue.timestamp});
    await me.onDisconnect().remove();
    final box = db.child('users/$uid/room');
    await box.remove();
    final event = await box.onValue.firstWhere((e) => e.snapshot.value != null);
    final code = '${event.snapshot.value}';
    await box.remove();
    await me.remove();
    return code;
  }

  static Future<void> cancelQueue() async {
    try {
      await db.child('queue/$uid').remove();
    } catch (_) {}
  }

  static Future<bool> _waitReady(String code, String who, Duration limit) async {
    try {
      await db
          .child('rooms/$code/ready/$who')
          .onValue
          .firstWhere((e) => e.snapshot.value == true)
          .timeout(limit);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Aspetta che nella stanza ci siano tutte e due e che siano pronte.
  static Future<Match> enter(String code) async {
    final room = db.child('rooms/$code');
    await room.child('ready/$uid').set(true);
    await room.child('left/$uid').onDisconnect().set(true);
    final e = await room.onValue.firstWhere((e) {
      final v = e.snapshot.value;
      if (v is! Map) return false;
      final ready = v['ready'];
      return v['guest'] != null &&
          ready is Map &&
          ready[v['host']] == true &&
          ready[v['guest']] == true;
    });
    final v = Map<String, Object?>.from(e.snapshot.value as Map);
    final host = v['host'] == uid;
    return Match(
      code: code,
      seed: (v['seed'] as num).toInt(),
      level: (v['level'] as num).toInt(),
      foe: '${host ? v['guest'] : v['host']}',
      foeName: '${host ? v['guestName'] : v['hostName']}',
    );
  }
}

/// Classifiche: sfida di oggi e record della Discesa. Si partecipa solo
/// scegliendo un nome nella schermata delle classifiche (Store.ranked).
class Rankings {
  static const top = 50;

  static bool get joined => Store.ranked && Store.nickname.length >= 2;

  static DatabaseReference _daily(Daily d) => Online.db.child('daily/${d.key}');
  static DatabaseReference get _descent => Online.db.child('descent');

  /// Manda i risultati non ancora inviati. Non lancia mai errori.
  static Future<void> sync() async {
    if (!joined || await Online.connect() != null) return;
    final name = Store.nickname;
    final day = Daily.today();
    final r = DailyResult.decode(Store.dailyResult(day.key));
    if (r != null && Store.stat('dailySent') != day.seed) {
      try {
        await _daily(day).child(Online.uid).set({
          'name': name,
          'score': dailyScore(r),
          'won': r.won,
          'pieces': r.pieces,
          'seconds': r.seconds,
          'depth': (r.depth.clamp(0.0, 1.0) * 100).round(),
          'at': ServerValue.timestamp,
        });
      } catch (e) {
        // Già inviata (un solo tentativo): va bene così.
        debugPrint('Classifica sfida: $e');
      }
      // Anche se c'era già: è comunque una riga nostra da togliere all'uscita.
      Store.addRankedDay(day.key);
      Store.setStat('dailySent', day.seed);
    }
    final best = Store.bestDepth;
    if (best > 0 && best > Store.stat('descentSent')) {
      try {
        await _descent.child(Online.uid).set({
          'name': name,
          'score': best,
          'depth': best,
          'at': ServerValue.timestamp,
        });
      } catch (e) {
        // Sul server c'è già un record più alto (per esempio dopo un azzeramento).
        debugPrint('Classifica discesa: $e');
      }
      Store.setStat('descentSent', best);
    }
  }

  /// Le proprie righe: ogni sfida mandata (più quella di oggi) e la Discesa.
  static Map<String?, DatabaseReference> _mine() {
    final uid = Online.uid;
    return {
      for (final k in {...Store.rankedDays, Daily.today().key})
        k: Online.db.child('daily/$k/$uid'),
      null: _descent.child(uid),
    };
  }

  /// Cambia il nome anche nelle righe già inviate.
  static Future<void> rename(String name) async {
    if (await Online.connect() != null) return;
    for (final ref in _mine().values) {
      try {
        if ((await ref.child('score').get()).exists) {
          await ref.child('name').set(name);
        }
      } catch (_) {}
    }
  }

  /// Toglie tutte le proprie righe: le sfide di ogni giorno e la Discesa.
  /// I giorni che non si riescono a togliere restano in memoria per la
  /// prossima volta. Falso se qualcosa non è andato.
  static Future<bool> leave() async {
    if (await Online.connect() != null) return false;
    final done = <String>[];
    var ok = true;
    for (final MapEntry(key: day, value: ref) in _mine().entries) {
      try {
        await ref.remove();
        if (day != null) done.add(day);
      } catch (_) {
        ok = false;
      }
    }
    Store.forgetRankedDays(done);
    return ok;
  }

  /// Le migliori righe e la propria, se esiste. Lancia se non c'è rete.
  static Future<(List<RankEntry>, RankEntry?)> fetch({required bool daily}) async {
    final err = await Online.connect();
    if (err != null) throw err;
    final ref = daily ? _daily(Daily.today()) : _descent;
    final snap = await ref.orderByChild('score').limitToLast(top).get();
    final rows = ranked([
      for (final c in snap.children)
        if (RankEntry.parse(c.key, c.value) case final e?) e,
    ]);
    final mine = await ref.child(Online.uid).get();
    return (rows, RankEntry.parse(Online.uid, mine.value));
  }
}

/// Una partita online in corso.
class Match {
  Match({
    required this.code,
    required this.seed,
    required this.level,
    required this.foe,
    required this.foeName,
  });
  final String code, foe, foeName;
  final int seed, level;

  DatabaseReference get _room => Online.db.child('rooms/$code');

  /// Ultimo stato dell'avversaria e righe che ci ha mandato.
  String? foeState;
  int incoming = 0;
  bool foeLeft = false;
  final List<StreamSubscription<Object?>> _subs = [];
  double _sentAt = -1e9;

  void listen() {
    _subs
      ..add(_room.child('state/$foe').onValue.listen((e) {
        final v = e.snapshot.value;
        if (v is String) foeState = v;
      }))
      ..add(_room.child('hits/$foe').onChildAdded.listen((e) {
        final v = e.snapshot.value;
        if (v is num) incoming += v.toInt();
      }))
      ..add(_room.child('left/$foe').onValue.listen((e) {
        if (e.snapshot.value == true) foeLeft = true;
      }));
  }

  void attack(int n) {
    if (n > 0) _room.child('hits/${Online.uid}').push().set(n).ignore();
  }

  /// Manda il proprio campo, non più di quattro volte al secondo.
  void send(Game g, {bool force = false}) {
    if (!force && g.time - _sentAt < 250) return;
    _sentAt = g.time;
    _room.child('state/${Online.uid}').set(encodeState(g)).ignore();
  }

  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    try {
      await _room.child('left/${Online.uid}').set(true);
      // Uscite tutte e due: la stanza non serve più.
      if (foeLeft) await _room.remove();
    } catch (_) {}
  }
}

/// Stato compatto di un campo: caselle, pezzo, palombara, ghiaccio, esito.
String encodeState(Game g) => [
      g.grid.map((r) => r.join()).join(),
      '${g.piece.kind.shape}.${g.piece.turns}.${g.piece.x}.${g.piece.y}',
      '${g.diver.x}.${g.diver.y}.${g.diver.dir}',
      g.ice,
      g.status.index,
      g.air.round(),
    ].join('|');

/// Copia lo stato ricevuto su un campo usato solo per disegnare.
void applyState(Game g, String s) {
  final p = s.split('|');
  if (p.length != 6 || p[0].length != rows * cols) return;
  for (var y = 0; y < rows; y++) {
    for (var x = 0; x < cols; x++) {
      g.grid[y][x] = int.tryParse(p[0][y * cols + x]) ?? 0;
    }
  }
  final k = p[1].split('.').map(int.tryParse).toList();
  if (k.length == 4 && !k.contains(null)) {
    g.piece = Piece(PieceKind(k[0]! % shapes.length), k[1]!, k[2]!, k[3]!);
  }
  final d = p[2].split('.').map(int.tryParse).toList();
  if (d.length == 3 && !d.contains(null)) {
    g.diver = Diver(x: d[0]!, y: d[1]!, dir: d[2]!);
  }
  g.ice = int.tryParse(p[3]) ?? g.ice;
  final st = int.tryParse(p[4]) ?? 0;
  g.status = Status.values[st.clamp(0, Status.values.length - 1)];
  g.air = double.tryParse(p[5]) ?? g.air;
  g.critters.clear();
}
