import 'package:flutter/material.dart';

import '../i18n.dart';
import '../store.dart';

/// Scafandro della palombara.
class Suit {
  const Suit(this.id, this._it, this._en, this.price,
      {required this.helmet,
      required this.band,
      required this.visor,
      required this.body,
      required this.tank,
      required this.boot});
  final String id, _it, _en;
  final int price;
  final Color helmet, band, visor, body, tank, boot;
  String get name => tr(_it, _en);
}

/// Colori del fondale.
class Seabed {
  const Seabed(this.id, this._it, this._en, this.price,
      {required this.top, required this.bottom, required this.city});
  final String id, _it, _en;
  final int price;
  final Color top, bottom, city;
  String get name => tr(_it, _en);
}

const suits = [
  Suit('classic', 'Classico', 'Classic', 0,
      helmet: Color(0xFFFFCB45),
      band: Color(0xFFD99A1C),
      visor: Color(0xFF0B4753),
      body: Color(0xFFF3EAD2),
      tank: Color(0xFF4B8F97),
      boot: Color(0xFF7A4B12)),
  Suit('copper', 'Rame', 'Copper', 60,
      helmet: Color(0xFFD9774A),
      band: Color(0xFF9E4A26),
      visor: Color(0xFF12343B),
      body: Color(0xFF5FA8A0),
      tank: Color(0xFFB8C7C2),
      boot: Color(0xFF3B2A20)),
  Suit('red', 'Rosso faro', 'Lighthouse red', 90,
      helmet: Color(0xFFFFCB45),
      band: Color(0xFFD99A1C),
      visor: Color(0xFF0B4753),
      body: Color(0xFFE2472A),
      tank: Color(0xFFF3EAD2),
      boot: Color(0xFF2B2B2B)),
  Suit('coral', 'Corallo', 'Coral', 120,
      helmet: Color(0xFFFFB8A3),
      band: Color(0xFFFF6FAE),
      visor: Color(0xFF4A1440),
      body: Color(0xFFFF8FB8),
      tank: Color(0xFF5B2350),
      boot: Color(0xFF5B2350)),
  Suit('abyss', 'Abisso', 'Abyss', 180,
      helmet: Color(0xFF2E3A44),
      band: Color(0xFF6FE3DF),
      visor: Color(0xFF6FE3DF),
      body: Color(0xFF1B252C),
      tank: Color(0xFF6FE3DF),
      boot: Color(0xFF0B1115)),
  Suit('gold', 'Oro', 'Gold', 350,
      helmet: Color(0xFFFFE08A),
      band: Color(0xFFFFFFFF),
      visor: Color(0xFF7A4B12),
      body: Color(0xFFFFCB45),
      tank: Color(0xFFFFF6E0),
      boot: Color(0xFF7A4B12)),
];

const seabeds = [
  Seabed('lagoon', 'Laguna', 'Lagoon', 0,
      top: Color(0xFF0E6470), bottom: Color(0xFF042730), city: Color(0xFF0A4A55)),
  Seabed('polar', 'Notte polare', 'Polar night', 100,
      top: Color(0xFF1B3B6F), bottom: Color(0xFF060D1F), city: Color(0xFF14305A)),
  Seabed('volcano', 'Vulcano', 'Volcano', 150,
      top: Color(0xFF5A2A24), bottom: Color(0xFF1A0B0A), city: Color(0xFF7A3320)),
  Seabed('wreck', 'Relitto', 'Wreck', 200,
      top: Color(0xFF3D5A3A), bottom: Color(0xFF0E1A10), city: Color(0xFF2B4029)),
];

Suit get currentSuit =>
    suits.firstWhere((s) => s.id == Store.suit, orElse: () => suits.first);
Seabed get currentSeabed => seabeds.firstWhere((s) => s.id == Store.seabed,
    orElse: () => seabeds.first);
