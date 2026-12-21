import 'package:flutter/material.dart';

import '../core/bot.dart';
import '../core/levels.dart';
import '../i18n.dart';
import '../store.dart';
import 'art.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'specials_screen.dart';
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
                    Text(
                      tr('Porta la palombara sul fondale prima che il ghiaccio la raggiunga.', 'Get the diver to the sea floor before the ice reaches her.'),
                      style: bodyStyle,
                    ),
                    const SizedBox(height: 18),
                    BigButton(tr('Livello ${Store.best + 1}', 'Level ${Store.best + 1}'),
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
                    Text(tr('Discesa', 'Descent'),
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                      tr('Piani sempre nuovi e sempre più profondi. Ogni tre piani scegli un potenziamento; se perdi ricominci da capo.', 'New floors, ever deeper. Every three floors you pick an upgrade; lose and you start over.') +
                      '${Store.bestDepth > 0 ? tr(' Record: ${Store.bestDepth} piani.', ' Best: ${Store.bestDepth} floors.') : ''}',
                      style: bodyStyle,
                    ),
                    const SizedBox(height: 10),
                    BigButton(tr('Inizia la discesa', 'Start the descent'),
                        onTap: () => _open(const GameScreen(descent: true))),
                    const SizedBox(height: 26),
                    Text(tr('Sfida l’IA', 'Versus AI'),
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(
                      tr('Stesso campo, stessi pezzi: vince chi tocca il fondale per primo. Due o più righe insieme mandano righe di roccia sul fondo dell’avversaria.', 'Same board, same pieces: first to touch the sea floor wins. Clearing two or more lines at once sends rock rows under your rival.'),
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
                    Row(
                      children: [
                        Expanded(
                          child: BigButton(
                            tr('Blocchi speciali', 'Special blocks'),
                            color: Tint.panel,
                            ink: Tint.text,
                            onTap: () => _open(const SpecialsScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BigButton(
                            tr('Impostazioni', 'Settings'),
                            color: Tint.panel,
                            ink: Tint.text,
                            onTap: () => _open(const SettingsScreen()),
                          ),
                        ),
                      ],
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
