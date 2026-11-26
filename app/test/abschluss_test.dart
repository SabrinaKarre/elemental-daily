import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 8000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

Finder tagZelle(String beschreibung) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == beschreibung,
);

/// Durchgang ab 1.11.2026, alle Tage bis gestern geschafft; die Uhr
/// steht auf Diät-Tag [heuteTag] (Testtag 15).
({AppZustand z, void Function(int) springe}) amTag(int heuteTag) {
  var zeit = DateTime(2026, 11, 1, 9);
  final z = AppZustand(
    testDaten(angelegtAm: zeit, einrichtungFertig: true),
    uhr: () => zeit,
  );
  for (var i = 1; i < heuteTag; i++) {
    for (final e in z.heute.plan) {
      z.abhaken(e.id, erledigt: true);
    }
    zeit = zeit.add(const Duration(days: 1));
  }
  return (z: z, springe: (tage) => zeit = zeit.add(Duration(days: tage)));
}

void main() {
  test('Abschließen geht erst ab dem ersten Wartetag', () {
    expect(amTag(15).z.kannAbschliessen, isFalse);
    expect(amTag(16).z.kannAbschliessen, isTrue);
  });

  test('Abschluss merkt sich Tag und Notiz', () {
    final (:z, :springe) = amTag(18);
    z.diaetAbschliessen('  Ergebnis unauffällig  ');
    expect(z.durchgang.abgeschlossenAm, '2026-11-18');
    expect(z.durchgang.ergebnisNotiz, 'Ergebnis unauffällig');
    expect(z.kannAbschliessen, isFalse);
    springe(3);
    expect(z.abschlussOderHeute, '2026-11-18');
  });

  testWidgets('Knopf, Feier, Abschlusskarte und Pokal im Kalender', (
    tester,
  ) async {
    handyGross(tester);
    final (:z, springe: _) = amTag(17);
    await tester.pumpWidget(ElementalDailyApp(zustand: z));

    await tester.tap(find.text('Ergebnis da? Diät abschließen'));
    await tester.pumpAndSettle();
    expect(find.text('Diät abschließen'), findsWidgets);
    await tester.enterText(
      find.widgetWithText(TextField, 'Testergebnis (freiwillig)'),
      'Alles gut',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Diät abschließen'));
    await tester.pumpAndSettle();

    expect(
      find.text('Du hast es wirklich durchgezogen. Ich bin so stolz auf dich!'),
      findsOneWidget,
    );
    expect(find.text('16 Tage geschafft'), findsOneWidget);
    expect(find.text('Alles gut'), findsOneWidget);
    expect(find.text('Übersicht als PDF'), findsOneWidget);
    // Die Tagesansicht ist weg.
    expect(find.text('Erledigt'), findsNothing);

    await tester.tap(find.text('Kalender'));
    await tester.pumpAndSettle();
    expect(tagZelle('17., heute, Diät abgeschlossen'), findsOneWidget);
    // Nach dem Abschluss keine Wartetage mehr
    expect(tagZelle('18.'), findsOneWidget);
    expect(find.text('Diät geschafft!'), findsOneWidget);
  });

  testWidgets('Neuer Durchgang bringt die Tagesansicht zurück', (tester) async {
    handyGross(tester);
    final (:z, springe: _) = amTag(17);
    z.diaetAbschliessen('');
    await tester.pumpWidget(ElementalDailyApp(zustand: z));
    expect(find.text('Übersicht als PDF'), findsOneWidget);

    z.neuenDurchgangStarten();
    await tester.pumpAndSettle();
    expect(find.text('Tag 1'), findsOneWidget);
    expect(find.text('Ergebnis da? Diät abschließen'), findsNothing);
  });
}
