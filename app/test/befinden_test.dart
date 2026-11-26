import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

final morgens = DateTime(2026, 11, 2, 7, 0);

AppZustand neuerZustand({Einstellungen? einstellungen}) => AppZustand(
  testDaten(
    angelegtAm: morgens,
    einrichtungFertig: true,
    einstellungen: einstellungen,
  ),
  uhr: () => morgens,
);

Future<void> zeigen(WidgetTester tester, AppZustand z) async {
  // Sehr hoch, damit die Karte ganz unten sichtbar ist.
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ElementalDailyApp(zustand: z));
}

void main() {
  testWidgets('Befinden antippen speichert, nochmal antippen hebt auf', (
    tester,
  ) async {
    final z = neuerZustand();
    await zeigen(tester, z);
    expect(find.text('Wie geht es dir?'), findsOneWidget);

    await tester.tap(find.text('Mittel'));
    await tester.tap(find.text('Leicht'));
    await tester.tap(find.text('Unauffällig'));
    await tester.pump();
    expect(z.heute.befinden.energie, 2);
    expect(z.heute.befinden.bauch, 1);
    expect(z.heute.befinden.stuhlgang, 'normal');

    await tester.tap(find.text('Mittel'));
    await tester.pump();
    expect(z.heute.befinden.energie, isNull);
  });

  testWidgets('Hunger und Schlaf lassen sich abschalten', (tester) async {
    final z = neuerZustand(
      einstellungen: Einstellungen(
        hungerAbfragen: false,
        schlafAbfragen: false,
      ),
    );
    await zeigen(tester, z);
    expect(find.text('Hunger'), findsNothing);
    expect(find.text('Schlaf letzte Nacht'), findsNothing);
    expect(find.text('Energie'), findsOneWidget);
  });

  testWidgets('Hunger, Schlaf und Notizen werden gespeichert', (tester) async {
    final z = neuerZustand();
    await zeigen(tester, z);

    await tester.tap(find.text('Etwas'));
    await tester.tap(find.text('Okay'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Notizen (freiwillig)'),
      'Heute viel spazieren gewesen',
    );
    await tester.pump();

    expect(z.heute.befinden.hunger, 1);
    expect(z.heute.befinden.schlaf, 2);
    expect(z.heute.befinden.notizen, 'Heute viel spazieren gewesen');
    // Befinden allein zählt nicht als erledigter Punkt.
    expect(find.text('0/7'), findsOneWidget);
  });
}
