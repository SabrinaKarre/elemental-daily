import 'package:flutter/material.dart';

import 'daten/speicher.dart';
import 'design.dart';
import 'einrichtung/einrichtung_seite.dart';
import 'erinnerungen/benachrichtigungen.dart';
import 'hauptseite.dart';
import 'zustand.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final speicher = await Speicher.oeffnen();
  final daten = await speicher.laden();
  // Beim allerersten Start entsteht so die Speicherdatei.
  await speicher.speichern(daten);
  final benachrichtigungen = await HandyBenachrichtigungen.starten();
  final zustand = AppZustand(
    daten,
    speicher: speicher,
    benachrichtigungen: benachrichtigungen,
  );
  benachrichtigungen
    ..mitAppVerbinden(zustand)
    ..neuPlanen(daten);
  // Kommt die App wieder nach vorn, neu planen: Vielleicht ist ein neuer
  // Tag angebrochen, oder eine Erlaubnis wurde inzwischen erteilt.
  AppLifecycleListener(onResume: () => benachrichtigungen.neuPlanen(daten));
  runApp(ElementalDailyApp(zustand: zustand));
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
      // Beim allerersten Start kommt der Einrichtungsassistent.
      home: ListenableBuilder(
        listenable: zustand,
        builder: (context, _) => zustand.daten.einrichtungFertig
            ? Hauptseite(zustand: zustand)
            : EinrichtungSeite(zustand: zustand),
      ),
    );
  }
}
