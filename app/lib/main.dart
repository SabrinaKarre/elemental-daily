import 'package:flutter/material.dart';

import 'daten/modell.dart';
import 'daten/speicher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final speicher = await Speicher.oeffnen();
  final daten = await speicher.laden();
  // Beim allerersten Start entsteht so die Speicherdatei.
  await speicher.speichern(daten);
  runApp(ElementalDailyApp(daten: daten));
}

// Farben aus dem Design Minz-Koralle (siehe BAUPLAN.md, Abschnitt Design).
const mint = Color(0xFFE6F6EC);
const koralle = Color(0xFFFF8A6B);
const dunkelgruen = Color(0xFF17392E);
const gedaempft = Color(0xFF4C7466);

class ElementalDailyApp extends StatelessWidget {
  const ElementalDailyApp({super.key, required this.daten});

  final AppDaten daten;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Elemental Daily',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: koralle),
        scaffoldBackgroundColor: mint,
      ),
      home: StartPlatzhalter(daten: daten),
    );
  }
}

/// Vorläufiger Startbildschirm, bis die Heute-Ansicht gebaut ist.
/// Zeigt, dass Speichern und Laden funktionieren.
class StartPlatzhalter extends StatelessWidget {
  const StartPlatzhalter({super.key, required this.daten});

  final AppDaten daten;

  @override
  Widget build(BuildContext context) {
    final erster = daten.angelegtAm;
    final ersterStart =
        '${erster.day}.${erster.month}.${erster.year}, '
        '${erster.hour}:${erster.minute.toString().padLeft(2, '0')} Uhr';
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Elemental Daily',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: dunkelgruen,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Hier entsteht deine App 🌱',
              style: TextStyle(fontSize: 18, color: gedaempft),
            ),
            const SizedBox(height: 32),
            Text(
              'Erster Start: $ersterStart\n'
              'Vorlage: ${daten.vorlage.length} Einträge gespeichert',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: gedaempft),
            ),
          ],
        ),
      ),
    );
  }
}
