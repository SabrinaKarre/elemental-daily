// Was Bakti im Tagesverlauf sagt (Texte aus BAUPLAN.md).

enum BaktiStimmung { verschlafen, froehlich, feiert }

typedef BaktiSpruch = ({String titel, String text, BaktiStimmung stimmung});

/// Vorläufig, bis die neuen Etappen-Sprüche kommen. Einen eigenen
/// Abendspruch gibt es nicht mehr (entschieden am 07.12.2026).
BaktiSpruch baktiSpruch({required int erledigt, required int gesamt}) {
  final offen = gesamt - erledigt;
  if (gesamt > 0 && offen == 0) {
    return (
      titel: 'Tag geschafft!',
      text: 'Alles erledigt. Ich feiere mit dir!',
      stimmung: BaktiStimmung.feiert,
    );
  }
  if (erledigt == 0) {
    return (
      titel: 'Guten Morgen',
      text: 'Guten Morgen… *gähn*… Lass uns sanft starten.',
      stimmung: BaktiStimmung.verschlafen,
    );
  }
  if (offen == 1) {
    return (
      titel: 'Endspurt!',
      text: 'Nur noch einer! Fast geschafft.',
      stimmung: BaktiStimmung.froehlich,
    );
  }
  if (erledigt * 2 >= gesamt) {
    return (
      titel: 'Super!',
      text: 'Halber Tag, halbe Miete. Du machst das gut.',
      stimmung: BaktiStimmung.froehlich,
    );
  }
  return (
    titel: 'Gut gemacht!',
    text: 'Der Anfang ist gemacht!',
    stimmung: BaktiStimmung.froehlich,
  );
}
