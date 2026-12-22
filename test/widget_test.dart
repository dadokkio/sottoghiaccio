import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sottoghiaccio/core/bot.dart';
import 'package:sottoghiaccio/main.dart';
import 'package:sottoghiaccio/ui/game_screen.dart';

void main() {
  for (final size in const [Size(360, 640), Size(412, 915)]) {
    testWidgets('il gioco sta in ${size.width}x${size.height}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const SottoghiaccioApp());
      expect(find.text('Sottoghiaccio'), findsOneWidget);
      final list = find.byType(Scrollable).first;
      await t.scrollUntilVisible(find.text('Discesa'), 150, scrollable: list);
      await t.tap(find.text('Discesa'));
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(find.text('Inizia la discesa'), 150,
          scrollable: list);
      expect(find.text('Inizia la discesa'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Sfida'), -150, scrollable: list);
      await t.tap(find.text('Sfida'));
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(find.text('Spietata'), 150, scrollable: list);
      expect(find.text('Spietata'), findsOneWidget);

      await t.pumpWidget(const MaterialApp(home: GameScreen(level: 6)));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.text('Cala'), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 50));
      await t.tap(find.text('Pausa'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('Riprendi'), findsOneWidget);

      await t.pumpWidget(
          const MaterialApp(home: GameScreen(key: Key('v'), rival: Skill.fierce)));
      for (var i = 0; i < 100; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(t.takeException(), isNull);

      await t.pumpWidget(const MaterialApp(
          home: GameScreen(key: Key('d'), descent: true)));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Piano 1'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }
}
