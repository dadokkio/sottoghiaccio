import 'package:flutter/material.dart';

import '../core/daily.dart';
import '../core/ranking.dart';
import '../i18n.dart';
import '../online.dart';
import '../store.dart';
import 'style.dart';

/// Classifiche online: sfida di oggi e record della Discesa.
class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key, this.descent = false});

  /// Apre direttamente la scheda della Discesa.
  final bool descent;

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  final _name = TextEditingController(text: Store.nickname);
  int _reload = 0;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _checked(String raw) {
    final n = cleanName(raw);
    if (n.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Scegli un nome di almeno due lettere.',
              'Pick a name of at least two letters.'))));
      return null;
    }
    return n;
  }

  Future<void> _join() async {
    final n = _checked(_name.text);
    if (n == null) return;
    Store.setNickname(n);
    Store.setRanked(true);
    // Rimanda anche i risultati già fatti, se ci sono.
    Store.setStat('dailySent', 0);
    Store.setStat('descentSent', 0);
    setState(() {});
    await Rankings.sync();
    if (mounted) setState(() => _reload++);
  }

  Future<void> _rename() async {
    final c = TextEditingController(text: Store.nickname);
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Il tuo nome', 'Your name')),
        content: TextField(
            controller: c, maxLength: 16, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('Annulla', 'Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: Text(tr('Salva', 'Save'))),
        ],
      ),
    );
    c.dispose();
    if (raw == null || !mounted) return;
    final n = _checked(raw);
    if (n == null) return;
    Store.setNickname(n);
    _name.text = n;
    await Rankings.rename(n);
    if (mounted) setState(() => _reload++);
  }

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Uscire dalle classifiche?', 'Leave the leaderboards?')),
        content: Text(tr(
            'Tolgo il tuo nome e i tuoi risultati da tutte le classifiche (sfide di ogni giorno e Discesa), e non mando più risultati.',
            'I’ll remove your name and results from every leaderboard (every daily challenge and the Descent), and stop sending results.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Annulla', 'Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Esci', 'Leave'))),
        ],
      ),
    );
    if (ok != true) return;
    final done = await Rankings.leave();
    // Se qualcosa non è andato si resta dentro, così si può riprovare.
    if (done) Store.setRanked(false);
    if (!mounted) return;
    if (!done) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
              'Non sono riuscito a togliere tutti i tuoi risultati. Controlla di essere in rete e riprova.',
              'I couldn’t remove all your results. Check you are online and try again.'))));
    }
    setState(() => _reload++);
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        initialIndex: widget.descent ? 1 : 0,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr('Classifiche', 'Leaderboards')),
            backgroundColor: Tint.sea,
            actions: [
              if (Rankings.joined)
                PopupMenuButton<int>(
                  onSelected: (v) => v == 0 ? _rename() : _leave(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                        value: 0, child: Text(tr('Cambia nome', 'Change name'))),
                    PopupMenuItem(
                        value: 1,
                        child: Text(tr('Esci dalle classifiche',
                            'Leave the leaderboards'))),
                  ],
                ),
            ],
            bottom: TabBar(
              indicatorColor: Tint.brass,
              labelColor: Tint.text,
              unselectedLabelColor: Tint.soft,
              tabs: [
                Tab(text: tr('Sfida di oggi', 'Today’s challenge')),
                Tab(text: tr('Discesa', 'Descent')),
              ],
            ),
          ),
          body: SeaBackground(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    if (!Rankings.joined) _joinPanel(),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _Board(daily: true, key: ValueKey('d$_reload')),
                          _Board(daily: false, key: ValueKey('f$_reload')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _joinPanel() => Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Tint.deep,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Tint.brass, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                tr('Entra in classifica', 'Join the leaderboards'),
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(
                tr('Facoltativo. Il nome che scegli e i tuoi risultati (sfida del giorno e record della Discesa) saranno visibili a tutti. Puoi uscire quando vuoi.',
                    'Optional. The name you pick and your results (daily challenge and Descent record) will be visible to everyone. You can leave at any time.'),
                style: const TextStyle(color: Tint.soft, height: 1.35)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _name,
                    maxLength: 16,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: tr('Il tuo nome', 'Your name'),
                      filled: true,
                      fillColor: Tint.panel,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 130,
                  child: BigButton(tr('Partecipa', 'Join'),
                      color: Tint.brass, ink: Tint.onBrass, onTap: _join),
                ),
              ],
            ),
          ],
        ),
      );
}

/// Una classifica: carica, mostra, si riprova se manca la rete.
class _Board extends StatefulWidget {
  const _Board({super.key, required this.daily});
  final bool daily;

  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> {
  late Future<(List<RankEntry>, RankEntry?)> _rows = _load();

  Future<(List<RankEntry>, RankEntry?)> _load() async {
    await Rankings.sync();
    return Rankings.fetch(daily: widget.daily);
  }

  String _value(RankEntry e) {
    if (!widget.daily) {
      return e.depth == 1 ? tr('1 piano', '1 floor') : tr('${e.depth} piani', '${e.depth} floors');
    }
    if (!e.won) return tr('presa al ${e.depth}%', 'caught at ${e.depth}%');
    final t = '${e.seconds ~/ 60}:${(e.seconds % 60).toString().padLeft(2, '0')}';
    return tr('${e.pieces} pezzi · $t', '${e.pieces} pieces · $t');
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<(List<RankEntry>, RankEntry?)>(
        future: _rows,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(tr('Classifica non disponibile', 'Leaderboard unavailable'),
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(
                    tr('Controlla di essere in rete e riprova.',
                        'Check you are online and try again.'),
                    style: bodyStyle),
                const SizedBox(height: 16),
                BigButton(tr('Riprova', 'Try again'),
                    onTap: () => setState(() => _rows = _load())),
              ],
            );
          }
          final (rows, mine) = snap.data!;
          final me = Online.uid;
          final place = placeOf(rows, me);
          final hint = widget.daily
              ? (Store.dailyResult(Daily.today().key) == null
                  ? tr('Gioca la sfida di oggi per entrare in classifica.',
                      'Play today’s challenge to get on the board.')
                  : null)
              : (Store.bestDepth == 0
                  ? tr('Supera un piano della Discesa per entrare in classifica.',
                      'Clear a Descent floor to get on the board.')
                  : null);
          return RefreshIndicator(
            onRefresh: () async {
              final f = _load();
              setState(() => _rows = f);
              await f.catchError((_) => (<RankEntry>[], null));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (hint != null && Rankings.joined)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(hint, style: const TextStyle(color: Tint.soft)),
                  ),
                if (rows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(
                      child: Text(
                          tr('Ancora nessuno. Puoi essere la prima!',
                              'Nobody yet. You could be first!'),
                          style: bodyStyle),
                    ),
                  ),
                for (var i = 0; i < rows.length; i++)
                  _row('${i + 1}', rows[i], rows[i].uid == me),
                if (mine != null && place == null) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Center(
                        child: Text('…', style: TextStyle(color: Tint.soft))),
                  ),
                  _row('—', mine, true),
                ],
              ],
            ),
          );
        },
      );

  Widget _row(String place, RankEntry e, bool mine) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? Tint.brass : Tint.deep,
          borderRadius: BorderRadius.circular(12),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(
              color: mine ? Tint.onBrass : Tint.text,
              fontSize: 16,
              fontWeight: FontWeight.w700),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(place,
                    style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
              Expanded(
                  child: Text(e.name, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 8),
              Text(_value(e)),
            ],
          ),
        ),
      );
}
