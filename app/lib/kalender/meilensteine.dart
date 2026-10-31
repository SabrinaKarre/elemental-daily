// Meilensteine und Bakti-Sprüche (Texte aus BAUPLAN.md).
// Gezählt werden abgeschlossene Tage, keine Serie. Die Test-Meilensteine
// richten sich nach dem eingestellten Testtag.

typedef Meilenstein = ({String titel, String text});

/// Erreicht nach so vielen abgeschlossenen Tagen.
const _nachTagen = <int, Meilenstein>{
  1: (
    titel: 'Der erste Schritt',
    text: 'Du hast angefangen. Das ist oft der schwerste Teil!',
  ),
  3: (
    titel: 'Durchgehalten',
    text: 'Drei Tage! Die ersten sind oft die zähesten, und du bist noch da.',
  ),
  5: (
    titel: 'Eingewöhnung geschafft',
    text: 'Jetzt kommt Rhythmus in die Sache.',
  ),
  7: (
    titel: 'Eine Woche geschafft',
    text: 'Eine ganze Woche! Ich mache einen extra großen Hüpfer für dich.',
  ),
  10: (
    titel: 'Die Wende',
    text:
        'Ab jetzt kommt Bewegung in die Sache. Wenn du dich gerade schlapp '
        'fühlst: Das darf sein. Gönn dir Ruhe.',
  ),
};

const _warteSprueche = [
  'Warten ist auch eine Leistung. Atme durch.',
  'Ich bin auch ganz gespannt! Wir warten zusammen.',
  'Egal, was rauskommt: Du hast alles gegeben.',
  'Noch ein bisschen Geduld. Du schaffst das.',
];

/// Wie viele Tage nach dem Test gewartet wird (Ergebnis nach 3–4 Tagen).
const wartetage = 4;

/// Was Bakti im Kalender sagt.
///
/// [tagNummer] ist der heutige Diät-Tag, [abgeschlossen] die Zahl der
/// geschafften Tage im laufenden Durchgang.
Meilenstein meilensteinFuer({
  required int tagNummer,
  required int abgeschlossen,
  required int testtag,
}) {
  if (tagNummer == testtag - 3) {
    return (
      titel: 'Endspurt',
      text: 'Nur noch wenige Tage bis zum Test. Du bist so weit gekommen!',
    );
  }
  if (tagNummer == testtag - 1) {
    return (
      titel: 'Morgen ist Testtag',
      text: 'Morgen ist der große Tag. Ich drück dir alle Wimpern!',
    );
  }
  if (tagNummer == testtag) {
    return (
      titel: 'Testtag',
      text:
          'Du hast es bis hierher geschafft. Egal wie das Ergebnis wird: '
          'Das war richtig stark.',
    );
  }
  if (tagNummer > testtag && tagNummer <= testtag + wartetage) {
    return (
      titel: 'Warten aufs Ergebnis',
      text: _warteSprueche[(tagNummer - testtag - 1) % _warteSprueche.length],
    );
  }

  final erreicht = _nachTagen.keys.where((n) => n <= abgeschlossen);
  if (erreicht.isEmpty) {
    return (
      titel: 'Dein erster Meilenstein',
      text: 'Schließ einen Tag ab, dann feiern wir zusammen.',
    );
  }
  return _nachTagen[erreicht.last]!;
}
