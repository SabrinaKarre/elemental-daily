// Rechenregeln für den Tagesplan: Shakes neu verteilen und Mengen ans
// Tagesziel anpassen. Entschieden mit Sabrina am 30.10.2026:
// - Mengen: alle Zutaten im gleichen Verhältnis.
// - Uhrzeiten: erster und letzter Shake bleiben, die übrigen kommen in
//   gleichen Abständen dazwischen. Andere Einträge behalten ihren Abstand
//   zum Shake davor.

import 'modell.dart';

const _letzteMinute = 24 * 60 - 1;

int _aufFuenf(num minuten) =>
    ((minuten / 5).round() * 5).clamp(0, _letzteMinute);

List<PlanEintrag> _nachZeit(List<PlanEintrag> plan) {
  final mitStelle = plan.indexed.toList()
    ..sort((a, b) {
      final zeit = a.$2.minuten.compareTo(b.$2.minuten);
      return zeit != 0 ? zeit : a.$1.compareTo(b.$1);
    });
  return [for (final (_, e) in mitStelle) e];
}

/// Verteilt die Shakes neu, sodass es [anzahl] Stück gibt. Gibt einen neuen
/// Plan zurück, der alte bleibt unverändert.
///
/// Neue Shakes übernehmen Hinweis und Mengen vom ersten Shake. Shakes, die
/// „Shake 1“, „Shake 2“ … heißen, werden der Reihe nach neu nummeriert.
List<PlanEintrag> shakesVerteilen(List<PlanEintrag> plan, int anzahl) {
  final sortiert = _nachZeit(plan).map((e) => e.kopie()).toList();
  final alteShakes = sortiert.where((e) => e.art == EintragArt.shake).toList();
  if (anzahl < 1 || alteShakes.isEmpty || alteShakes.length == anzahl) {
    return sortiert;
  }

  // Zeitfenster: vom ersten bis zum letzten Shake. Gab es nur einen,
  // bekommt jeder weitere Shake fünf Stunden Abstand.
  final anfang = alteShakes.first.minuten;
  final ende = alteShakes.length > 1
      ? alteShakes.last.minuten
      : (anfang + (anzahl - 1) * 5 * 60).clamp(anfang, 22 * 60);
  final neueZeiten = [
    for (var i = 0; i < anzahl; i++)
      anzahl == 1
          ? anfang
          : _aufFuenf(anfang + (ende - anfang) * i / (anzahl - 1)),
  ];

  // Welcher neue Shake übernimmt die Einträge, die bisher am alten Shake
  // Nummer i hingen?
  int neueStelle(int alt) => alteShakes.length == 1
      ? 0
      : (alt * (anzahl - 1) / (alteShakes.length - 1)).round();

  // Andere Einträge: Abstand zum Shake davor merken.
  final verankert =
      <(PlanEintrag, int, int)>[]; // Eintrag, alte Stelle, Abstand
  var letzterShake = -1;
  for (final e in sortiert) {
    if (e.art == EintragArt.shake) {
      letzterShake++;
    } else if (letzterShake >= 0) {
      verankert.add((
        e,
        letzterShake,
        e.minuten - alteShakes[letzterShake].minuten,
      ));
    }
  }

  final vorlageShake = alteShakes.first;
  final neueShakes = [
    for (var i = 0; i < anzahl; i++)
      i < alteShakes.length
          ? alteShakes[i]
          : PlanEintrag(
              art: EintragArt.shake,
              name: 'Shake ${i + 1}',
              hinweis: vorlageShake.hinweis,
              minuten: 0,
              mengen: Map.of(vorlageShake.mengen),
            ),
  ];
  final nummeriert = RegExp(r'^Shake \d+$');
  for (final (i, s) in neueShakes.indexed) {
    s.minuten = neueZeiten[i];
    if (nummeriert.hasMatch(s.name)) s.name = 'Shake ${i + 1}';
  }
  for (final (e, alt, abstand) in verankert) {
    e.minuten = (neueZeiten[neueStelle(alt)] + abstand).clamp(0, _letzteMinute);
  }

  final behalten = {for (final s in neueShakes) s.id};
  return _nachZeit([
    for (final e in sortiert)
      if (e.art != EintragArt.shake || behalten.contains(e.id)) e,
    ...neueShakes.skip(alteShakes.length),
  ]);
}

/// Rechnet [rezept] (Gramm je Zutat) so um, dass es [zielKcal] ergibt.
/// Das Verhältnis der Zutaten bleibt gleich. Gerundet auf halbe Gramm.
/// Ergibt das Rezept 0 kcal, bleibt es, wie es ist.
Map<String, double> rezeptAnpassen(
  Map<String, double> rezept,
  List<Zutat> zutaten,
  double zielKcal,
) {
  final jetzt = kalorien(rezept, zutaten);
  if (jetzt <= 0) return Map.of(rezept);
  final faktor = zielKcal / jetzt;
  return rezept.map((id, g) => MapEntry(id, (g * faktor * 2).round() / 2));
}

/// Gibt allen Shakes im Plan dasselbe Rezept, passend zum Tagesziel.
/// Grundlage ist [rezept], sonst das des ersten Shakes mit Mengen.
void mengenAnsZielAnpassen(
  List<PlanEintrag> plan,
  List<Zutat> zutaten,
  int tagesziel, {
  Map<String, double>? rezept,
}) {
  final shakes = _nachZeit(plan)
      .where((e) => e.art == EintragArt.shake)
      .toList();
  if (shakes.isEmpty) return;
  final grundlage =
      rezept ??
      shakes
          .map((s) => s.mengen)
          .where((m) => kalorien(m, zutaten) > 0)
          .firstOrNull;
  if (grundlage == null) return;
  final angepasst = rezeptAnpassen(
    grundlage,
    zutaten,
    tagesziel / shakes.length,
  );
  for (final s in shakes) {
    s.mengen = Map.of(angepasst);
  }
}
