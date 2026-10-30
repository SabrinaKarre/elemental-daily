// Was Bakti im Tagesverlauf sagt (Texte aus BAUPLAN.md).

enum BaktiStimmung { verschlafen, froehlich, feiert }

typedef BaktiSpruch = ({String titel, String text, BaktiStimmung stimmung});

/// [allesVorbei]: Die Zeit des letzten offenen Eintrags ist schon länger
/// vorbei, der Tag wird also nicht mehr ganz geschafft.
BaktiSpruch baktiSpruch({
  required int erledigt,
  required int gesamt,
  required bool allesVorbei,
}) {
  final offen = gesamt - erledigt;
  if (gesamt > 0 && offen == 0) {
    return (
      titel: 'Tag geschafft!',
      text: 'Alles erledigt. Ich feiere mit dir!',
      stimmung: BaktiStimmung.feiert,
    );
  }
  if (allesVorbei) {
    return (
      titel: 'Schöner Abend',
      text: 'Nicht alles hat geklappt, und das ist völlig okay. Morgen ist ein neuer Tag.',
      stimmung: BaktiStimmung.froehlich,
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
