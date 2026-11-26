import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

/// Durchgang ab 2.11.2026, heute ist der 4.11. (Tag 3), 9 Uhr.
AppZustand zustandAmDritten() {
  final start = DateTime(2026, 11, 2, 9);
  final z = AppZustand(
    testDaten(
      angelegtAm: start,
      einrichtungFertig: true,
      durchgaenge: [Durchgang(start: '2026-11-02')],
    ),
    uhr: () => DateTime(2026, 11, 4, 9),
  );
  return z;
}

/// Findet eine Tageszelle über ihre Beschreibung für die Vorlesefunktion.
Finder tagZelle(String beschreibung) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == beschreibung,
);

Future<void> zumKalender(WidgetTester tester, AppZustand z) async {
  await tester.pumpWidget(ElementalDailyApp(zustand: z));
  await tester.tap(find.text('Kalender'));
  await tester.pumpAndSettle();
}

void main() {
  group('Im Zustand', () {
    test('nachtragen an einem anderen Tag ändert nur diesen Tag', () {
      final z = zustandAmDritten();
      const gestern = '2026-11-03';
      final shake = z
          .tag(gestern)
          .plan
          .firstWhere((e) => e.art == EintragArt.shake);
      z.befindenAendern((b) => b.energie = 2, datum: gestern);
      z.istMengeSetzen(shake.id, 'kollagen', 80, datum: gestern);
      expect(z.daten.tage[gestern]!.befinden.energie, 2);
      expect(z.daten.tage[gestern]!.istMengen[shake.id]!['kollagen'], 80);
      expect(z.heute.befinden.energie, isNull);
      z.istMengenZuruecksetzen(shake.id, datum: gestern);
      expect(z.daten.tage[gestern]!.istMengen, isEmpty);

      for (final e in z.tag(gestern).plan) {
        z.abhaken(e.id, erledigt: true, datum: gestern);
      }
      expect(z.daten.tage[gestern]!.abgeschlossen, isTrue);
      expect(z.abgeschlosseneTage, 1);
    });

    test('welche Tage sich öffnen lassen', () {
      final z = zustandAmDritten();
      expect(z.kannTagOeffnen('2026-11-01'), isFalse); // vor dem Start
      expect(z.kannTagOeffnen('2026-11-02'), isTrue);
      expect(z.kannTagOeffnen('2026-11-20'), isTrue); // Vorschau
      expect(z.tagNummerAm('2026-11-03'), 2);
      z.diaetAbschliessen('');
      expect(z.kannTagOeffnen('2026-11-05'), isFalse); // nach dem Ende
      expect(z.kannTagOeffnen('2026-11-04'), isTrue);
    });
  });

  group('Im Kalender antippen', () {
    testWidgets('vergangener Tag: ansehen und nachtragen', (tester) async {
      handyGross(tester);
      final z = zustandAmDritten();
      await zumKalender(tester, z);

      await tester.tap(tagZelle('3.'));
      await tester.pumpAndSettle();
      expect(find.text('Dienstag, 3. November'), findsOneWidget);
      expect(find.text('Tag 2'), findsOneWidget);
      expect(find.textContaining('NOCH OFFEN'), findsOneWidget);
      expect(find.text('Wie geht es dir?'), findsOneWidget);
      // Zeilen und Uhrzeiten bleiben fest: keine Plus-Knöpfe.
      expect(find.bySemanticsLabel('Zeile einfügen'), findsNothing);
      expect(find.text('Als Vorlage speichern'), findsNothing);

      await tester.tap(find.text('Erledigt'));
      await tester.pumpAndSettle();
      expect(z.daten.tage['2026-11-03']!.erledigt, hasLength(1));
      expect(z.heute.erledigt, isEmpty);

      await tester.tap(find.byTooltip('Zurück zum Kalender'));
      await tester.pumpAndSettle();
      expect(tagZelle('3., angefangen'), findsOneWidget);
    });

    testWidgets('künftiger Tag: Plan als Vorschau, ohne Abhaken', (
      tester,
    ) async {
      handyGross(tester);
      final z = zustandAmDritten();
      await zumKalender(tester, z);

      await tester.tap(tagZelle('10.'));
      await tester.pumpAndSettle();
      expect(find.text('Vorschau'), findsOneWidget);
      expect(find.text('Tag 9'), findsOneWidget);
      expect(find.text('Shake 1'), findsOneWidget);
      expect(find.text('Erledigt'), findsNothing);
      expect(find.bySemanticsLabel('Shake 1 abhaken'), findsNothing);
      expect(find.text('Wie geht es dir?'), findsNothing);
      expect(z.daten.tage.containsKey('2026-11-10'), isFalse);
    });

    testWidgets('heute: wechselt zu „Heute“', (tester) async {
      handyGross(tester);
      final z = zustandAmDritten();
      await zumKalender(tester, z);

      await tester.tap(tagZelle('4., heute'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ALS NÄCHSTES'), findsOneWidget);
      expect(find.byTooltip('Zurück zum Kalender'), findsNothing);
    });

    testWidgets('Tage vor dem Start lassen sich nicht öffnen', (tester) async {
      handyGross(tester);
      final z = zustandAmDritten();
      await zumKalender(tester, z);

      await tester.tap(tagZelle('1.'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Zurück zum Kalender'), findsNothing);
    });
  });
}
