// Farben aus dem Design Minz-Koralle (siehe BAUPLAN.md, Abschnitt Design).

import 'package:flutter/material.dart';

import 'daten/modell.dart';

const mint = Color(0xFFE6F6EC);
const mintHell = Color(0xFFDDF2E6);
const koralle = Color(0xFFFF8A6B);
const koralleText = Color(0xFF3A140A);
const koralleTextGedaempft = Color(0xFF5C1F10);
const gelb = Color(0xFFFFD84D);
const gelbText = Color(0xFF3D2F00);
const dunkelgruen = Color(0xFF17392E);
const gruen = Color(0xFF1F7A5C);
const gedaempft = Color(0xFF4C7466);
const durchgestrichen = Color(0xFF6F8F82);
const baktiMint = Color(0xFF7FD4A8);
const baeckchen = Color(0xFFFF9B85);
const infoBlau = Color(0xFFE5EEFC);
const infoBlauText = Color(0xFF2D5B9E);

const _feldRahmen = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(16)),
  borderSide: BorderSide(color: Color(0xFFB8DCC9), width: 2),
);

/// Aussehen der Eingabefelder in den Fenstern.
InputDecoration eingabeFeld(String beschriftung) => InputDecoration(
  labelText: beschriftung,
  filled: true,
  fillColor: const Color(0xFFF2FAF5),
  border: _feldRahmen,
  enabledBorder: _feldRahmen,
  focusedBorder: _feldRahmen.copyWith(
    borderSide: const BorderSide(color: gruen, width: 2),
  ),
);

/// Der große Korallen-Knopf zum Speichern.
final hauptKnopf = FilledButton.styleFrom(
  backgroundColor: koralle,
  foregroundColor: koralleText,
  minimumSize: const Size.fromHeight(52),
  textStyle: const TextStyle(
    fontFamily: 'Nunito',
    fontSize: 16,
    fontWeight: FontWeight.w900,
  ),
);

/// Symbol und zarte Farben je Art: Becher, Tropfen, Kapsel, Blatt.
({IconData symbol, Color hintergrund, Color farbe}) artAussehen(
  EintragArt art,
) => switch (art) {
  EintragArt.shake => (
    symbol: Icons.local_drink_outlined,
    hintergrund: mintHell,
    farbe: const Color(0xFF145440),
  ),
  EintragArt.elektrolyte => (
    symbol: Icons.water_drop_outlined,
    hintergrund: infoBlau,
    farbe: infoBlauText,
  ),
  EintragArt.binder || EintragArt.ergaenzung => (
    symbol: Icons.medication_outlined,
    hintergrund: const Color(0xFFF1ECFB),
    farbe: const Color(0xFF5B3FA3),
  ),
  EintragArt.eigener => (
    symbol: Icons.eco_outlined,
    hintergrund: const Color(0xFFFFF4CC),
    farbe: const Color(0xFF7A5A00),
  ),
};
