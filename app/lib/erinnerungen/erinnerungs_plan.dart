// Rechnet aus, welche Erinnerungen in den nächsten Tagen kommen sollen.
// Nur reine Rechnung ohne Handy-Technik, damit sie sich gut testen lässt.

import 'dart:convert';

import '../daten/modell.dart';

/// So viele Tage im Voraus werden Erinnerungen eingeplant. Bei jeder
/// Änderung und jedem App-Start wird neu geplant, so geht nie etwas aus.
const erinnerungsTage = 7;

/// Um so viele Minuten verschiebt „Später erinnern“.
const spaeterMinuten = 15;

/// Eine Erinnerung, die zu einer bestimmten Zeit kommen soll.
class Erinnerung {
  Erinnerung({
    required this.datum,
    required this.eintragId,
    required this.zeit,
    required this.titel,
    required this.text,
    this.spaeter = false,
  });

  /// Tag und Zeile, zu der die Erinnerung gehört.
  final String datum;
  final String eintragId;

  /// Wann sie kommt, in Ortszeit.
  final DateTime zeit;
  final String titel;
  final String text;

  /// Ob sie mit „Später erinnern“ entstanden ist.
  final bool spaeter;

  /// Feste Nummer für Android. Gleiche Zeile am gleichen Tag gibt immer
  /// dieselbe Nummer, so ersetzt eine verschobene Erinnerung die alte.
  int get nummer => erinnerungsNummer(datum, eintragId, spaeter: spaeter);

  /// Was die Benachrichtigung mit sich trägt, damit „Erledigt“ und
  /// „Später erinnern“ wissen, worum es geht.
  String get zusatz => jsonEncode({
    'd': datum,
    'e': eintragId,
    't': titel,
    'b': text,
    's': spaeter,
  });

  /// Liest [zusatz] wieder. Gibt null zurück, wenn es keiner von uns ist.
  static Erinnerung? ausZusatz(String? zusatz, {DateTime? zeit}) {
    if (zusatz == null) return null;
    try {
      final json = jsonDecode(zusatz) as Map<String, dynamic>;
      return Erinnerung(
        datum: json['d'] as String,
        eintragId: json['e'] as String,
        zeit: zeit ?? DateTime.now(),
        titel: json['t'] as String,
        text: json['b'] as String,
        spaeter: json['s'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  /// Dieselbe Erinnerung, [spaeterMinuten] nach [jetzt].
  Erinnerung spaeterAb(DateTime jetzt) => Erinnerung(
    datum: datum,
    eintragId: eintragId,
    zeit: jetzt.add(const Duration(minutes: spaeterMinuten)),
    titel: titel,
    text: text,
    spaeter: true,
  );
}

/// Nummer aus Datum und Zeile (FNV-1a, passt in eine Android-Ganzzahl).
int erinnerungsNummer(String datum, String eintragId, {bool spaeter = false}) {
  var hash = 0x811c9dc5;
  for (final zeichen in utf8.encode(
    '$datum|$eintragId|${spaeter ? 's' : 'n'}',
  )) {
    hash = ((hash ^ zeichen) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

/// Der freundliche Satz unter der Überschrift, je nach Art.
String baktiErinnerungsSpruch(EintragArt art) => switch (art) {
  EintragArt.shake => 'Bakti wartet schon.',
  EintragArt.elektrolyte => 'Bakti freut sich mit dir.',
  EintragArt.binder ||
  EintragArt.ergaenzung => 'Bakti hat für dich mitgedacht.',
  EintragArt.eigener => 'Bakti erinnert dich gern.',
};

/// Ob eine Uhrzeit in der Ruhezeit liegt (ganz genau, mit Datum).
bool zeitInRuhezeit(DateTime zeit, Einstellungen e) =>
    e.inRuhezeit(zeit.hour * 60 + zeit.minute);

/// Alle Erinnerungen, die ab [jetzt] in den nächsten [tage] Tagen kommen
/// sollen. Tage, die es noch nicht gibt, folgen der Vorlage.
List<Erinnerung> erinnerungenBerechnen(
  AppDaten daten,
  DateTime jetzt, {
  int tage = erinnerungsTage,
}) {
  final e = daten.einstellungen;
  final durchgang = daten.aktuellerDurchgang;
  if (!daten.einrichtungFertig ||
      !e.erinnerungenAn ||
      durchgang == null ||
      durchgang.abgeschlossen) {
    return [];
  }
  final ergebnis = <Erinnerung>[];
  for (var i = 0; i < tage; i++) {
    // So bleibt es auch bei der Zeitumstellung der richtige Kalendertag.
    final tagBeginn = DateTime(jetzt.year, jetzt.month, jetzt.day + i);
    final datum = datumText(tagBeginn);
    final tag = daten.tage[datum];
    final plan = tag?.plan ?? daten.vorlage;
    for (final eintrag in plan) {
      if (!eintrag.erinnern) continue;
      if (tag != null && tag.erledigt.contains(eintrag.id)) continue;
      if (e.inRuhezeit(eintrag.minuten)) continue;
      final zeit = DateTime(
        tagBeginn.year,
        tagBeginn.month,
        tagBeginn.day,
        eintrag.minuten ~/ 60,
        eintrag.minuten % 60,
      );
      if (!zeit.isAfter(jetzt)) continue;
      final spruch = baktiErinnerungsSpruch(eintrag.art);
      final hinweis = hinweisMitZusatz(eintrag, e);
      ergebnis.add(
        Erinnerung(
          datum: datum,
          eintragId: eintrag.id,
          zeit: zeit,
          titel: 'Zeit für ${eintrag.name}',
          text: hinweis.isEmpty ? spruch : '$spruch $hinweis',
        ),
      );
    }
  }
  ergebnis.sort((a, b) => a.zeit.compareTo(b.zeit));
  return ergebnis;
}

/// Ob eine mit „Später erinnern“ verschobene Erinnerung noch kommen darf:
/// Die Zeile gibt es noch, sie soll erinnern und ist nicht abgehakt.
bool spaeterNochGueltig(AppDaten daten, Erinnerung erinnerung) {
  final e = daten.einstellungen;
  if (!e.erinnerungenAn || (daten.aktuellerDurchgang?.abgeschlossen ?? true)) {
    return false;
  }
  final tag = daten.tage[erinnerung.datum];
  final plan = tag?.plan ?? daten.vorlage;
  final eintrag = plan.where((p) => p.id == erinnerung.eintragId).firstOrNull;
  return eintrag != null &&
      eintrag.erinnern &&
      !(tag?.erledigt.contains(eintrag.id) ?? false);
}
