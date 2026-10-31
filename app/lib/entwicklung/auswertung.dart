// Auswertung von „Wie geht es dir?“ über einen Zeitraum, für die Kurven
// in der Entwicklung (und später für die PDF-Übersicht). Bewusst nur
// Beschreibungen, keine Bewertungen oder Empfehlungen.

import '../daten/modell.dart';

enum Zeitraum { woche, monat, alles }

/// Was gemessen wird, mit Wertebereich und Beschriftungen.
class Messgroesse {
  const Messgroesse({
    required this.name,
    required this.min,
    required this.max,
    required this.stufen,
    required this.wert,
  });

  final String name;
  final int min;
  final int max;
  final Map<int, String> stufen;
  final int? Function(Befinden) wert;

  /// Beschriftung für einen Durchschnitt, gerundet auf die nächste Stufe.
  String stufeFuer(double schnitt) =>
      stufen[schnitt.round().clamp(min, max)] ?? '';
}

final energie = Messgroesse(
  name: 'Energie',
  min: 1,
  max: 3,
  stufen: const {1: 'Niedrig', 2: 'Mittel', 3: 'Gut'},
  wert: (b) => b.energie,
);
final bauch = Messgroesse(
  name: 'Bauch',
  min: 0,
  max: 2,
  stufen: const {0: 'Ruhig', 1: 'Leicht', 2: 'Stark'},
  wert: (b) => b.bauch,
);
final hunger = Messgroesse(
  name: 'Hunger',
  min: 0,
  max: 2,
  stufen: const {0: 'Kein', 1: 'Etwas', 2: 'Stark'},
  wert: (b) => b.hunger,
);
final schlaf = Messgroesse(
  name: 'Schlaf',
  min: 1,
  max: 3,
  stufen: const {1: 'Schlecht', 2: 'Okay', 3: 'Gut'},
  wert: (b) => b.schlaf,
);

/// Die Tage eines Zeitraums, der heute endet, als "2026-11-02"-Texte.
/// „Alles“ beginnt am Start des Durchgangs.
List<String> zeitraumTage(Zeitraum zeitraum, String heute, String start) {
  final ende = datumAusText(heute);
  final anzahl = switch (zeitraum) {
    Zeitraum.woche => 7,
    Zeitraum.monat => 30,
    Zeitraum.alles => ende.difference(datumAusText(start)).inDays + 1,
  };
  return [
    for (var i = anzahl.clamp(1, 100000) - 1; i >= 0; i--)
      datumText(ende.subtract(Duration(days: i))),
  ];
}

/// Werte einer Messgröße für jeden Tag, null wo nichts eingetragen ist.
List<int?> reihe(AppDaten daten, List<String> tage, Messgroesse groesse) => [
  for (final t in tage)
    if (daten.tage[t] case final tag?) groesse.wert(tag.befinden) else null,
];

/// Durchschnitt der eingetragenen Werte, null wenn es keine gibt.
double? schnitt(Iterable<int?> werte) {
  final da = werte.whereType<int>().toList();
  if (da.isEmpty) return null;
  return da.reduce((a, b) => a + b) / da.length;
}

/// Vergleich mit dem Zeitraum davor, z. B. „↑ mehr als letzte Woche“.
/// Null, wenn es für einen Vergleich nicht genug Einträge gibt.
String? vergleich(
  AppDaten daten,
  Zeitraum zeitraum,
  String heute,
  Messgroesse groesse,
) {
  if (zeitraum == Zeitraum.alles) return null;
  final laenge = zeitraum == Zeitraum.woche ? 7 : 30;
  final ende = datumAusText(heute);
  List<String> tage(int abstand) => [
    for (var i = laenge - 1; i >= 0; i--)
      datumText(ende.subtract(Duration(days: i + abstand))),
  ];
  final jetzt = schnitt(reihe(daten, tage(0), groesse));
  final vorher = schnitt(reihe(daten, tage(laenge), groesse));
  if (jetzt == null || vorher == null) return null;
  final wort = zeitraum == Zeitraum.woche ? 'letzte Woche' : 'letzten Monat';
  final unterschied = jetzt - vorher;
  if (unterschied > 0.25) return '↑ mehr als $wort';
  if (unterschied < -0.25) return '↓ weniger als $wort';
  return 'ähnlich wie $wort';
}

/// Was Bakti unter den Kurven sagt. Beschreibt nur, was eingetragen wurde.
String baktiHinweis(AppDaten daten, List<String> tage) {
  final eingetragen = tage.where((t) {
    final b = daten.tage[t]?.befinden;
    return b != null && (b.energie ?? b.bauch ?? b.hunger ?? b.schlaf) != null;
  }).length;
  if (eingetragen == 0) {
    return 'Trag bei „Wie geht es dir?“ ein, wie es dir geht. '
        'Dann zeige ich dir hier deine Entwicklung.';
  }
  final letzteBauch = reihe(daten, tage, bauch).whereType<int>().toList();
  if (letzteBauch.length >= 3 &&
      letzteBauch.skip(letzteBauch.length - 3).every((w) => w == 0)) {
    return 'Dein Bauch war bei den letzten drei Einträgen ruhig.';
  }
  return eingetragen == 1
      ? 'Du hast an einem Tag eingetragen, wie es dir geht. Schön, dass du dabei bist!'
      : 'Du hast an $eingetragen Tagen eingetragen, wie es dir geht. '
            'Schön, dass du dranbleibst!';
}
