import 'package:flutter/material.dart';

import '../i18n.dart';
import '../store.dart';
import 'art.dart';
import 'cosmetics.dart';
import 'style.dart';

/// Pallina di perla accanto ai numeri.
class PearlCount extends StatelessWidget {
  const PearlCount(this.n, {super.key, this.color = Tint.text});
  final int n;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                  center: Alignment(-.4, -.4),
                  colors: [Color(0xFFFFFFFF), Color(0xFFBFD8DA)]),
            ),
          ),
          const SizedBox(width: 6),
          Text('$n',
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w900, color: color)),
        ],
      );
}

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  void _tap(String id, int price, VoidCallback use) {
    if (Store.owned.contains(id)) {
      setState(use);
      return;
    }
    if (Store.buy(id, price)) {
      setState(use);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr(
              'Ti servono altre ${price - Store.pearls} perle. Le trovi nei forzieri.',
              'You need ${price - Store.pearls} more pearls. Find them in chests.'))));
    }
  }

  Widget _item({
    required String name,
    required String id,
    required int price,
    required bool inUse,
    required CustomPainter preview,
    required VoidCallback use,
  }) {
    final owned = Store.owned.contains(id);
    return Material(
      color: inUse ? const Color(0xFF3A2F0B) : Tint.deep,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: inUse
            ? const BorderSide(color: Tint.brass, width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: inUse ? null : () => _tap(id, price, use),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Expanded(
                  child: CustomPaint(
                      painter: preview, size: Size.infinite)),
              const SizedBox(height: 6),
              Text(name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              if (inUse)
                Text(tr('In uso', 'In use'),
                    style: const TextStyle(color: Tint.brass))
              else if (owned)
                Text(tr('Usa', 'Use'), style: const TextStyle(color: Tint.soft))
              else
                PearlCount(price,
                    color: Store.pearls >= price ? Tint.text : Tint.soft),
            ],
          ),
        ),
      ),
    );
  }

  Widget _grid(List<Widget> items) => GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .72,
        children: items,
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(tr('Negozio', 'Shop')),
          backgroundColor: Tint.sea,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: PearlCount(Store.pearls)),
            ),
          ],
        ),
        body: SeaBackground(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    tr('Le perle escono dai forzieri: più casse apri, più ne trovi. Ne danno anche le stelle nuove, le combo e la sfida del giorno.',
                        'Pearls come out of chests: the more crates you open, the more you find. New stars, combos and the daily challenge give some too.'),
                    style: bodyStyle,
                  ),
                  const SizedBox(height: 20),
                  Text(tr('Scafandri', 'Diving suits'),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  _grid([
                    for (final s in suits)
                      _item(
                        name: s.name,
                        id: s.id,
                        price: s.price,
                        inUse: Store.suit == s.id,
                        preview: _SuitPreview(s),
                        use: () => Store.wear(s.id),
                      ),
                  ]),
                  const SizedBox(height: 24),
                  Text(tr('Fondali', 'Seabeds'),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  _grid([
                    for (final b in seabeds)
                      _item(
                        name: b.name,
                        id: b.id,
                        price: b.price,
                        inUse: Store.seabed == b.id,
                        preview: _SeabedPreview(b),
                        use: () => Store.setSeabed(b.id),
                      ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      );
}

class _SuitPreview extends CustomPainter {
  const _SuitPreview(this.suit);
  final Suit suit;

  @override
  void paint(Canvas c, Size size) {
    final s = size.shortestSide * .8;
    c.save();
    c.translate((size.width - s) / 2, (size.height - s) / 2);
    Art.diver(c, s, 0, 0, 1, 0, idle: true, suit: suit);
    c.restore();
  }

  @override
  bool shouldRepaint(_SuitPreview old) => old.suit != suit;
}

class _SeabedPreview extends CustomPainter {
  const _SeabedPreview(this.bed);
  final Seabed bed;

  @override
  void paint(Canvas c, Size size) {
    final r = Offset.zero & size;
    c.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(8)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bed.top, bed.bottom],
        ).createShader(r),
    );
    final city = Paint()..color = bed.city;
    for (final (x, h, w) in const [(.05, .5, .25), (.35, .35, .2), (.6, .6, .3)]) {
      c.drawRect(
          Rect.fromLTWH(size.width * x, size.height * (1 - h),
              size.width * w, size.height * h),
          city);
    }
  }

  @override
  bool shouldRepaint(_SeabedPreview old) => old.bed != bed;
}
