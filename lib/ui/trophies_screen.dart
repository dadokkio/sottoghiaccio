import 'package:flutter/material.dart';

import '../i18n.dart';
import '../store.dart';
import '../trophies.dart';
import 'style.dart';

class TrophiesScreen extends StatelessWidget {
  const TrophiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final figures = [
      (tr('Partite', 'Games'), Store.stat('games')),
      (tr('Fondali', 'Sea floors'), Store.stat('wins')),
      (tr('Righe', 'Lines'), Store.stat('lines')),
      (tr('Casse', 'Crates'), Store.stat('crates')),
      (tr('Vetri', 'Glass'), Store.stat('glass')),
      (tr('Combo', 'Combos'), Store.stat('combos')),
      (tr('Stelle', 'Stars'), Store.totalStars),
      (tr('Piano record', 'Best floor'), Store.bestDepth),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Trofei', 'Trophies')),
        backgroundColor: Tint.sea,
      ),
      body: SeaBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: .78,
                  children: [
                    for (final (label, n) in figures)
                      Container(
                        decoration: BoxDecoration(
                            color: Tint.deep,
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FittedBox(
                              child: Text('$n',
                                  style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      color: Tint.brass)),
                            ),
                            Text(label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13, color: Tint.soft)),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                for (final t in trophyList)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: t.done ? const Color(0xFF3A2F0B) : Tint.deep,
                      borderRadius: BorderRadius.circular(14),
                      border: t.done
                          ? Border.all(color: Tint.brass, width: 2)
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.emoji_events,
                            size: 34,
                            color: t.done ? Tint.brass : Tint.panel),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.title,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900)),
                              Text(t.desc, style: bodyStyle),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  minHeight: 6,
                                  value: (t.value() / t.goal).clamp(0.0, 1.0),
                                  backgroundColor: const Color(0xFF02171D),
                                  color: Tint.brass,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                  '${t.value().clamp(0, t.goal)} / ${t.goal}',
                                  style: const TextStyle(
                                      fontSize: 13, color: Tint.soft)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
