import 'package:flutter/material.dart';

import '../audio.dart';
import '../core/bot.dart';
import '../core/levels.dart';
import '../store.dart';
import 'art.dart';
import 'game_screen.dart';
import 'legend.dart';
import 'style.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SeaBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SizedBox(
                        height: 130, child: CustomPaint(painter: _Hero())),
                    const Text('Sottoghiaccio', style: titleStyle),
                    const SizedBox(height: 8),
                    const Text(
                      'Porta la palombara sul fondale prima che il ghiaccio la raggiunga.',
                      style: bodyStyle,
                    ),
                    const SizedBox(height: 18),
                    BigButton('Livello ${Store.best + 1}',
                        onTap: () => _open(GameScreen(level: Store.best))),
                    const SizedBox(height: 14),
                    GridView.count(
                      crossAxisCount: 5,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.3,
                      children: [
                        for (var i = 0; i < levels.length; i++)
                          FilledButton(
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor:
                                  i <= Store.best ? Tint.panel : Tint.deep,
                              foregroundColor:
                                  i <= Store.best ? Tint.text : Tint.soft,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _open(GameScreen(level: i)),
                            child: Text('${i + 1}'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    const Text('Discesa',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                      'Piani sempre nuovi e sempre più profondi. Ogni tre piani scegli un potenziamento; se perdi ricominci da capo.'
                      '${Store.bestDepth > 0 ? ' Record: ${Store.bestDepth} piani.' : ''}',
                      style: bodyStyle,
                    ),
                    const SizedBox(height: 10),
                    BigButton('Inizia la discesa',
                        onTap: () => _open(const GameScreen(descent: true))),
                    const SizedBox(height: 26),
                    const Text('Sfida l’IA',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    const Text(
                      'Stesso campo, stessi pezzi: vince chi tocca il fondale per primo. Due o più righe insieme abbassano il ghiaccio all’avversaria.',
                      style: bodyStyle,
                    ),
                    const SizedBox(height: 10),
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
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Suoni', style: bodyStyle),
                      value: !Sfx.muted,
                      onChanged: (v) => setState(() => Store.setMuted(!v)),
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      shape: const Border(),
                      title: const Text('Blocchi speciali', style: bodyStyle),
                      children: [Legend(specialInfo.keys)],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _Hero extends CustomPainter {
  const _Hero();

  @override
  void paint(Canvas canvas, Size size) {
    final ice = Path()..addRect(Rect.fromLTWH(0, 0, size.width, 16));
    for (var i = 0; i < 12; i++) {
      final a = size.width / 12 * i;
      ice
        ..moveTo(a, 15)
        ..lineTo(a + size.width / 24, i.isEven ? 38 : 28)
        ..lineTo(a + size.width / 12, 15)
        ..close();
    }
    canvas.drawPath(ice, Paint()..color = Tint.ice);
    const s = 44.0;
    final y = size.height - 26;
    for (var x = 0; x * 26 < size.width; x++) {
      Art.cell(canvas, Offset(x * 26, y), 26,
          x == 5 ? Cell.glass : (x == 9 ? Cell.air : Cell.rock), x);
    }
    canvas.save();
    canvas.translate(26, y - s);
    Art.diver(canvas, s, 0, 0, 1, 0, idle: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Hero old) => false;
}
