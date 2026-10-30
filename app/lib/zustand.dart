// Hält die App-Daten, ändert sie und speichert nach jeder Änderung.
// Die Ansichten hören auf diesen Zustand und zeichnen sich bei
// Änderungen neu.

import 'package:flutter/foundation.dart';

import 'daten/modell.dart';
import 'daten/speicher.dart';

class AppZustand extends ChangeNotifier {
  /// [speicher] darf in Tests fehlen, dann wird nichts auf die Festplatte
  /// geschrieben. [uhr] lässt sich in Tests auf eine feste Zeit stellen.
  AppZustand(this.daten, {this.speicher, DateTime Function()? uhr})
    : _uhr = uhr ?? DateTime.now {
    // Bis der Einrichtungsassistent gebaut ist: Ohne Durchgang beginnt
    // heute Tag 1.
    if (daten.durchgaenge.isEmpty) {
      daten.durchgaenge.add(Durchgang(start: heuteDatum));
      _speichern();
    }
  }

  final AppDaten daten;
  final Speicher? speicher;
  final DateTime Function() _uhr;
  Future<void> _letzteSpeicherung = Future.value();

  DateTime get jetzt => _uhr();
  String get heuteDatum => datumText(jetzt);
  Durchgang get durchgang => daten.aktuellerDurchgang!;
  int get heuteTagNummer => durchgang.tagNummer(heuteDatum);

  /// Der Tag zu einem Datum. Gibt es ihn noch nicht, entsteht eine frische
  /// Kopie der Vorlage. Gespeichert wird sie erst bei der ersten Änderung,
  /// damit Vorlagen-Änderungen bis dahin noch durchschlagen.
  TagEintrag tag(String datum) =>
      daten.tage[datum] ??
      TagEintrag(
        datum: datum,
        durchgangId: durchgang.id,
        plan: daten.vorlage.map((e) => e.kopie()).toList(),
      );

  TagEintrag get heute => tag(heuteDatum);

  /// Plan eines Tages, nach Uhrzeit sortiert.
  List<PlanEintrag> sortierterPlan(TagEintrag tag) =>
      [...tag.plan]..sort((a, b) => a.minuten.compareTo(b.minuten));

  /// Hakt einen Eintrag von heute ab oder nimmt das Häkchen zurück.
  /// Sind alle Einträge erledigt, gilt der Tag als abgeschlossen.
  void abhaken(String eintragId, {required bool erledigt}) {
    final tag = daten.tage.putIfAbsent(heuteDatum, () => heute);
    if (erledigt) {
      tag.erledigt.add(eintragId);
    } else {
      tag.erledigt.remove(eintragId);
    }
    tag.abgeschlossen =
        tag.plan.isNotEmpty &&
        tag.plan.every((e) => tag.erledigt.contains(e.id));
    _speichern();
  }

  void _speichern() {
    notifyListeners();
    final ziel = speicher;
    if (ziel == null) return;
    // Nacheinander speichern, nie zwei Mal gleichzeitig.
    _letzteSpeicherung = _letzteSpeicherung.then((_) => ziel.speichern(daten));
  }

  /// Wartet, bis alles auf der Festplatte ist (für Tests).
  Future<void> fertigGespeichert() => _letzteSpeicherung;
}
