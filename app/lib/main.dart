import 'package:flutter/material.dart';

import 'daten/speicher.dart';
import 'design.dart';
import 'heute/heute_seite.dart';
import 'zustand.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final speicher = await Speicher.oeffnen();
  final daten = await speicher.laden();
  // Beim allerersten Start entsteht so die Speicherdatei.
  await speicher.speichern(daten);
  runApp(ElementalDailyApp(zustand: AppZustand(daten, speicher: speicher)));
}

class ElementalDailyApp extends StatelessWidget {
  const ElementalDailyApp({super.key, required this.zustand});

  final AppZustand zustand;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Elemental Daily',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: koralle),
        scaffoldBackgroundColor: mint,
        fontFamily: 'Nunito',
        textTheme: ThemeData.light().textTheme.apply(
          fontFamily: 'Nunito',
          bodyColor: dunkelgruen,
          displayColor: dunkelgruen,
        ),
      ),
      home: HeuteSeite(zustand: zustand),
    );
  }
}
