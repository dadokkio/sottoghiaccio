import 'package:flutter/material.dart';

import '../audio.dart';
import '../i18n.dart';
import '../music.dart';
import '../store.dart';
import 'style.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Widget _switch(String title, String help, bool value, void Function(bool) set) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: bodyStyle),
        subtitle: Text(help, style: const TextStyle(color: Tint.soft)),
        value: value,
        activeThumbColor: Tint.brass,
        onChanged: (v) => setState(() => set(v)),
      );

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('Azzerare i progressi?', 'Reset progress?')),
        content: Text(tr(
            'Si cancellano i livelli sbloccati e il record della discesa. Non si può annullare.',
            'Unlocked levels and your descent record will be deleted. This can’t be undone.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(tr('Annulla', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('Azzera', 'Reset'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    Store.resetProgress();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Progressi azzerati', 'Progress reset'))));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(tr('Impostazioni', 'Settings')),
          backgroundColor: Tint.sea,
        ),
        body: SeaBackground(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(tr('Lingua', 'Language'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  SegmentedButton<Lang>(
                    segments: const [
                      ButtonSegment(value: Lang.it, label: Text('Italiano')),
                      ButtonSegment(value: Lang.en, label: Text('English')),
                    ],
                    selected: {lang},
                    onSelectionChanged: (s) =>
                        setState(() => Store.setLang(s.first)),
                  ),
                  const SizedBox(height: 24),
                  Text(tr('Gioco', 'Game'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w900)),
                  _switch(tr('Suoni', 'Sound'), tr('Effetti sonori del gioco', 'Game sound effects'),
                      !Sfx.muted, (v) => Store.setMuted(!v)),
                  _switch(tr('Musica', 'Music'),
                      tr('Cambia con la profondità e si fa tesa quando il ghiaccio è vicino', 'Changes with depth and gets tense when the ice is close'),
                      Music.enabled, Store.setMusic),
                  _switch(tr('Vibrazione', 'Vibration'),
                      tr('Quando posi un pezzo, fai righe o arriva un attacco', 'When a piece lands, lines clear or an attack arrives'),
                      Store.haptics, Store.setHaptics),
                  _switch(tr('Anteprima dei passi', 'Step preview'),
                      tr('I pallini gialli che mostrano dove andrà la palombara', 'The yellow dots that show where the diver will go'),
                      Store.showPath, Store.setShowPath),
                  _switch(tr('Comandi per mancini', 'Left-handed controls'),
                      tr('Croce a destra, bottoni a sinistra', 'D-pad on the right, buttons on the left'),
                      Store.leftHanded, Store.setLeftHanded),
                  _switch(tr('Inverti Ruota e Cala', 'Swap Rotate and Drop'),
                      tr('Cala in alto, Ruota in basso', 'Drop on top, Rotate below'),
                      Store.swapButtons, Store.setSwapButtons),
                  const SizedBox(height: 24),
                  Text(tr('Progressi', 'Progress'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                    tr('Livello raggiunto: ${Store.best + 1}. Record della discesa: ${Store.bestDepth} piani.',
                        'Level reached: ${Store.best + 1}. Descent record: ${Store.bestDepth} floors.'),
                    style: bodyStyle,
                  ),
                  const SizedBox(height: 12),
                  BigButton(tr('Azzera i progressi', 'Reset progress'),
                      color: Tint.panel, ink: Tint.text, onTap: _reset),
                ],
              ),
            ),
          ),
        ),
      );
}
