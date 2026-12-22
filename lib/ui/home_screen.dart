import 'dart:math';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/bot.dart';
import '../core/daily.dart';
import '../core/levels.dart';
import '../i18n.dart';
import '../online.dart';
import '../store.dart';
import 'art.dart';
import 'game_screen.dart';
import 'editor_screen.dart';
import 'online_screen.dart';
import 'ranking_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'specials_screen.dart';
import 'trophies_screen.dart';
import 'style.dart';

enum Mode { adventure, descent, versus }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Mode _mode = Mode.values[Store.mode.clamp(0, Mode.values.length - 1)];

  @override
  void initState() {
    super.initState();
    // Risultati rimasti indietro (per esempio senza rete).
    Rankings.sync();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  void _pick(Mode m) {
    Store.setMode(m.index);
    setState(() => _mode = m);
  }

  static String _name(Mode m) => switch (m) {
        Mode.adventure => tr('Avventura', 'Adventure'),
        Mode.descent => tr('Discesa', 'Descent'),
        Mode.versus => tr('Sfida', 'Versus'),
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SeaBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SizedBox(
                        height: 110, child: CustomPaint(painter: _Hero())),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Expanded(
                            child: Text('Sottoghiaccio', style: titleStyle)),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: PearlCount(Store.pearls),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr('Porta la palombara sul fondale prima che il ghiaccio la raggiunga.',
                          'Get the diver to the sea floor before the ice reaches her.'),
                      style: bodyStyle,
                    ),
                    const SizedBox(height: 18),
                    _dailyCard(),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        for (final m in Mode.values) ...[
                          if (m != Mode.adventure) const SizedBox(width: 10),
                          Expanded(
                            child: _ModeTile(
                              name: _name(m),
                              mode: m,
                              selected: m == _mode,
                              onTap: () => _pick(m),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Tint.deep,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Tint.coral, width: 2),
                      ),
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        alignment: Alignment.topCenter,
                        child: Column(
                          key: ValueKey(_mode),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: switch (_mode) {
                            Mode.adventure => _adventure(),
                            Mode.descent => _descent(),
                            Mode.versus => _versus(),
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.8,
                      children: [
                        for (final (label, screen) in [
                          (tr('Guida', 'Guide'), const SpecialsScreen()),
                          (tr('Negozio', 'Shop'), const ShopScreen()),
                          (tr('Trofei', 'Trophies'), const TrophiesScreen()),
                          (tr('Editor', 'Editor'), const MyLevelsScreen()),
                          (tr('Tutorial', 'Tutorial'),
                              const GameScreen(tutorial: true)),
                          (tr('Opzioni', 'Settings'), const SettingsScreen()),
                        ])
                          BigButton(label,
                              color: Tint.panel,
                              ink: Tint.text,
                              onTap: () => _open(screen)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _dailyCard() {
    final day = Daily.today();
    final r = DailyResult.decode(Store.dailyResult(day.key));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Tint.ice,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Tint.onIce),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                      tr('Sfida del giorno · ${day.label}',
                          'Daily challenge · ${day.label}'),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900)),
                ),
                if (Store.stat('streak') > 0)
                  Text(
                      tr('serie ${Store.stat('streak')}',
                          'streak ${Store.stat('streak')}'),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              r == null
                  ? tr('Un piano uguale per tutti, un solo tentativo.',
                      'One floor, the same for everyone, one try.')
                  : r.share(day.label, tr).split('\n').skip(1).join('\n'),
              style: const TextStyle(fontSize: 15, height: 1.35),
            ),
            const SizedBox(height: 10),
            if (r == null)
              BigButton(tr('Gioca la sfida', 'Play the challenge'),
                  color: Tint.onIce,
                  ink: Tint.ice,
                  onTap: () => _open(const GameScreen(daily: true)))
            else
              BigButton(tr('Condividi · torna domani', 'Share · back tomorrow'),
                  color: Tint.onIce,
                  ink: Tint.ice,
                  onTap: () => Share.share(r.share(day.label, tr))),
            const SizedBox(height: 8),
            BigButton(tr('Classifica di oggi', 'Today’s leaderboard'),
                color: Tint.ice,
                ink: Tint.onIce,
                onTap: () => _open(const RankingScreen())),
          ],
        ),
      ),
    );
  }

  List<Widget> _adventure() => [
        Text(
          tr('${levels.length} livelli fatti a mano. I primi presentano un blocco speciale alla volta, poi si mescolano.',
              '${levels.length} handmade levels. The first ones introduce one special block at a time, then they mix.'),
          style: bodyStyle,
        ),
        const SizedBox(height: 14),
        BigButton(
          tr('Gioca il livello ${Store.best + 1}',
              'Play level ${Store.best + 1}'),
          onTap: () => _open(Store.tutorialDone || Store.best > 0
              ? GameScreen(level: Store.best)
              : const GameScreen(tutorial: true)),
        ),
        const SizedBox(height: 14),
        Text(
            tr('Oppure scegli un livello · stelle ${Store.totalStars} su ${levels.length * 3}',
                'Or pick a level · stars ${Store.totalStars} of ${levels.length * 3}'),
            style: const TextStyle(color: Tint.soft)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.05,
          children: [
            for (var i = 0; i < levels.length; i++)
              FilledButton(
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: i <= Store.best ? Tint.panel : Tint.sea,
                  foregroundColor: i <= Store.best ? Tint.text : Tint.soft,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _open(GameScreen(level: i)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${i + 1}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final bit in const [1, 2, 4])
                          Icon(
                            Store.starsOf(i) & bit != 0
                                ? Icons.star
                                : Icons.star_border,
                            size: 12,
                            color: Store.starsOf(i) & bit != 0
                                ? Tint.brass
                                : Tint.soft,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ];

  List<Widget> _descent() => [
        Text(
          tr('Piani sempre nuovi e sempre più profondi. Ogni tre piani scegli un potenziamento. Se perdi, ricominci da capo.',
              'New floors, ever deeper. Every three floors you pick an upgrade. Lose and you start over.'),
          style: bodyStyle,
        ),
        const SizedBox(height: 12),
        Text(
          Store.bestDepth > 0
              ? tr('Record: ${Store.bestDepth} piani', 'Best: ${Store.bestDepth} floors')
              : tr('Nessun record ancora', 'No record yet'),
          style: const TextStyle(
              color: Tint.brass, fontSize: 18, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 14),
        BigButton(tr('Inizia la discesa', 'Start the descent'),
            onTap: () => _open(const GameScreen(descent: true))),
        const SizedBox(height: 8),
        BigButton(tr('Classifica', 'Leaderboard'),
            color: Tint.panel,
            ink: Tint.text,
            onTap: () => _open(const RankingScreen(descent: true))),
      ];

  List<Widget> _versus() => [
        BigButton(tr('Sfida online', 'Online versus'),
            onTap: () => _open(const OnlineScreen())),
        const SizedBox(height: 6),
        Text(
            tr('Contro un’altra persona: partita veloce o un’amica con un codice.',
                'Against another person: quick match or a friend with a code.'),
            style: const TextStyle(color: Tint.soft)),
        const SizedBox(height: 18),
        Text(
          tr('Contro l’IA, stesso campo e stessi pezzi: vince chi tocca il fondale per primo. Due o più righe insieme mandano righe di roccia sul fondo dell’avversaria.',
              'Against the AI, same board and same pieces: first to the sea floor wins. Two or more lines at once send rock rows under your rival.'),
          style: bodyStyle,
        ),
        const SizedBox(height: 14),
        for (final s in Skill.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BigButton(
              s.label,
              color: Tint.brass,
              ink: Tint.onBrass,
              onTap: () => _open(GameScreen(rival: s)),
            ),
          ),
      ];
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.name,
    required this.mode,
    required this.selected,
    required this.onTap,
  });
  final String name;
  final Mode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? Tint.coral : Tint.panel,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 112,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomPaint(
                      size: const Size(64, 56), painter: _ModeIcon(mode)),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: selected ? Tint.onCoral : Tint.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _ModeIcon extends CustomPainter {
  const _ModeIcon(this.mode);
  final Mode mode;

  @override
  void paint(Canvas c, Size size) {
    const s = 14.0;
    switch (mode) {
      case Mode.adventure:
        for (var x = 0; x < 4; x++) {
          Art.cell(c, Offset(4 + x * s, size.height - s), s,
              x == 2 ? Cell.air : Cell.rock, x);
        }
        c.save();
        c.translate(14, size.height - s - 30);
        Art.diver(c, 30, 0, 0, 1, 0, idle: true);
        c.restore();
      case Mode.descent:
        for (var r = 0; r < 3; r++) {
          for (var x = 0; x < 4 - r; x++) {
            Art.cell(c, Offset(4 + (r + x) * s, 14 + r * s), s,
                Cell.rock, x + r);
          }
        }
        final arrow = Paint()
          ..color = Tint.brass
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        c.drawLine(const Offset(10, 4), const Offset(10, 40), arrow);
        c.drawPath(
            Path()
              ..moveTo(3, 32)
              ..lineTo(10, 41)
              ..lineTo(17, 32),
            arrow);
      case Mode.versus:
        for (final ox in const [2.0, 36.0]) {
          c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(ox, 2, 26, size.height - 4),
                const Radius.circular(6)),
            Paint()..color = Tint.deep,
          );
          for (var x = 0; x < 2; x++) {
            Art.cell(c, Offset(ox + x * 13, size.height - 17), 13,
                Cell.rock, x);
          }
          c.save();
          c.translate(ox + 2, size.height - 17 - 22);
          Art.diver(c, 22, 0, 0, ox < 10 ? 1 : -1, 0, idle: true);
          c.restore();
        }
        c.drawRect(Rect.fromLTWH(0, 2, size.width, 6),
            Paint()..color = Tint.ice);
    }
  }

  @override
  bool shouldRepaint(_ModeIcon old) => old.mode != mode;
}

class _Hero extends CustomPainter {
  const _Hero();

  @override
  void paint(Canvas canvas, Size size) {
    final ice = Path()..addRect(Rect.fromLTWH(0, 0, size.width, 14));
    for (var i = 0; i < 12; i++) {
      final a = size.width / 12 * i;
      ice
        ..moveTo(a, 13)
        ..lineTo(a + size.width / 24, i.isEven ? 34 : 25)
        ..lineTo(a + size.width / 12, 13)
        ..close();
    }
    canvas.drawPath(ice, Paint()..color = Tint.ice);
    final y = size.height - 26;
    for (var x = 0; x * 26 < size.width; x++) {
      Art.cell(canvas, Offset(x * 26, y), 26,
          x == 5 ? Cell.glass : (x == 9 ? Cell.air : Cell.rock), x);
    }
    final chest = min(size.width - 40, 26.0 * 11.5);
    Art.chest(canvas, Offset(chest, y), 40, 28, 0);
    canvas.save();
    canvas.translate(26, y - 44);
    Art.diver(canvas, 44, 0, 0, 1, 0, idle: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Hero old) => false;
}
