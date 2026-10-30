import 'package:flutter/material.dart';

void main() {
  runApp(const ElementalDailyApp());
}

// Farben aus dem Design Minz-Koralle (siehe BAUPLAN.md, Abschnitt Design).
const mint = Color(0xFFE6F6EC);
const koralle = Color(0xFFFF8A6B);
const dunkelgruen = Color(0xFF17392E);
const gedaempft = Color(0xFF4C7466);

class ElementalDailyApp extends StatelessWidget {
  const ElementalDailyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Elemental Daily',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: koralle),
        scaffoldBackgroundColor: mint,
      ),
      home: const StartPlatzhalter(),
    );
  }
}

/// Vorläufiger Startbildschirm, bis die Heute-Ansicht gebaut ist.
class StartPlatzhalter extends StatelessWidget {
  const StartPlatzhalter({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Elemental Daily',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: dunkelgruen,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Hier entsteht deine App 🌱',
              style: TextStyle(fontSize: 18, color: gedaempft),
            ),
          ],
        ),
      ),
    );
  }
}
