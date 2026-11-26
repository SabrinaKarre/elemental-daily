import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/kalender/meilensteine.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

String titel(int tag, int abgeschlossen, {int testtag = 15}) => meilensteinFuer(
  tagNummer: tag,
  abgeschlossen: abgeschlossen,
  testtag: testtag,
).titel;

/// Ein Zustand mit Durchgang ab 2.11.2026; die ersten [geschafft] Tage
/// sind komplett abgehakt. Die Uhr steht auf dem Tag danach.
AppZustand mitGeschafftenTagen(int geschafft) {
  var zeit = DateTime(2026, 11, 2, 9);
  final z = AppZustand(
    testDaten(angelegtAm: zeit, einrichtungFertig: true),
    uhr: () => zeit,
  );
  for (var i = 0; i < geschafft; i++) {
    for (final e in z.heute.plan) {
      z.abhaken(e.id, erledigt: true);
    }
    zeit = zeit.add(const Duration(days: 1));
  }
  return z;
}

/// Findet eine Tageszelle über ihre Beschreibung für die Vorlesefunktion.
Finder tagZelle(String beschreibung) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == beschreibung,
);

void main() {
  group('Meilensteine', () {
    test('zählen geschaffte Tage, keine Serie', () {
      expect(titel(1, 0), 'Dein erster Meilenstein');
      expect(titel(2, 1), 'Der erste Schritt');
      // Tag 6, aber nur 4 geschafft: weiter bei „Durchgehalten“
      expect(titel(6, 4), 'Durchgehalten');
      expect(titel(6, 5), 'Eingewöhnung geschafft');
      expect(titel(9, 7), 'Eine Woche geschafft');
      expect(titel(11, 10), 'Die Wende');
    });

    test('richten sich nach dem Testtag', () {
      expect(titel(12, 11), 'Endspurt');
      expect(titel(14, 13), 'Morgen ist Testtag');
      expect(titel(15, 14), 'Testtag');
      expect(titel(16, 15), 'Warten aufs Ergebnis');
      expect(titel(19, 18), 'Warten aufs Ergebnis');
      expect(titel(20, 19), 'Die Wende');
      // Anderer Testtag
      expect(titel(20, 19, testtag: 20), 'Testtag');
      expect(titel(17, 16, testtag: 20), 'Endspurt');
    });

    test('in der Wartezeit wechseln die Sprüche', () {
      final texte = {
        for (var t = 16; t <= 19; t++)
          meilensteinFuer(tagNummer: t, abgeschlossen: 10, testtag: 15).text,
      };
      expect(texte.length, 4);
    });
  });

  group('Kalender', () {
    testWidgets('zeigt Monat, geschaffte Tage und den Meilenstein', (
      tester,
    ) async {
      handyGross(tester);
      final z = mitGeschafftenTagen(3);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      await tester.tap(find.text('Kalender'));
      await tester.pumpAndSettle();

      expect(find.text('November'), findsOneWidget);
      expect(tagZelle('2., geschafft'), findsOneWidget);
      expect(tagZelle('5., heute'), findsOneWidget);
      // Testtag ist Tag 15 = 16.11., danach 4 Wartetage
      expect(tagZelle('16., Testtag'), findsOneWidget);
      expect(tagZelle('17., Warten aufs Ergebnis'), findsOneWidget);
      expect(find.text('Durchgehalten'), findsOneWidget);
      expect(find.text('3 Tage geschafft'), findsOneWidget);
      // Keine Kalorien im Kalender
      expect(find.textContaining('kcal'), findsNothing);
    });

    testWidgets('Funken kommen nur einmal', (tester) async {
      handyGross(tester);
      final z = mitGeschafftenTagen(1);
      expect(z.daten.tage['2026-11-02']!.funkenGezeigt, isFalse);

      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      // Unsichtbarer Kalender spielt keine Funken.
      await tester.pumpAndSettle();
      expect(z.daten.tage['2026-11-02']!.funkenGezeigt, isFalse);

      await tester.tap(find.text('Kalender'));
      await tester.pumpAndSettle();
      expect(z.daten.tage['2026-11-02']!.funkenGezeigt, isTrue);
    });

    testWidgets('blättern und mit „Heute“ zurück', (tester) async {
      handyGross(tester);
      final z = mitGeschafftenTagen(0);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      await tester.tap(find.text('Kalender'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Vorheriger Monat'));
      await tester.pumpAndSettle();
      expect(find.text('Oktober'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Nächster Monat'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Nächster Monat'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Nächster Monat'));
      await tester.pumpAndSettle();
      expect(find.text('Januar 2027'), findsOneWidget);

      await tester.tap(find.text('Heute').first);
      await tester.pumpAndSettle();
      expect(find.text('November'), findsOneWidget);
    });
  });
}
