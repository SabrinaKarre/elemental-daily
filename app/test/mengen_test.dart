import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zahlen.dart';
import 'package:elemental_daily/zustand.dart';

final morgens = DateTime(2026, 11, 2, 7, 40);

/// Zustand mit zwei Zutaten und geplanten Mengen in allen Shakes.
/// Je Shake: 60 g × 3,6 + 45 g × 3,8 = 387 kcal.
AppZustand mitZutaten() {
  final kollagen = Zutat(name: 'Kollagen', kcalPro100g: 360);
  final malto = Zutat(name: 'Maltodextrin', kcalPro100g: 380);
  final daten = testDaten(
    angelegtAm: morgens,
    einrichtungFertig: true,
    einstellungen: Einstellungen(tagesziel: 1400, zutaten: [kollagen, malto]),
  );
  for (final e in daten.vorlage.where((e) => e.art == EintragArt.shake)) {
    e.mengen = {kollagen.id: 60, malto.id: 45};
  }
  return AppZustand(daten, uhr: () => morgens);
}

void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

void main() {
  group('Zahlen auf Deutsch', () {
    test('lesen mit Komma oder Punkt', () {
      expect(zahlLesen('12,5'), 12.5);
      expect(zahlLesen('12.5'), 12.5);
      expect(zahlLesen(' 7 '), 7);
      expect(zahlLesen(''), isNull);
      expect(zahlLesen('abc'), isNull);
    });

    test('schreiben', () {
      expect(zahlText(12), '12');
      expect(zahlText(12.5), '12,5');
      expect(kcalText(1236.4), '1.236 kcal');
      expect(kcalText(387), '387 kcal');
    });
  });

  group('Ist-Mengen', () {
    test('ändern nur den einen Shake von heute', () {
      final z = mitZutaten();
      final shake1 = z.heute.plan.firstWhere((e) => e.name == 'Shake 1');
      final kollagen = z.zutaten.first;
      expect(z.kalorienHeute, closeTo(3 * 387, 0.01));

      z.istMengeSetzen(shake1.id, kollagen.id, 50);

      // 10 g Kollagen weniger = 36 kcal weniger
      expect(z.kalorienHeute, closeTo(3 * 387 - 36, 0.01));
      expect(z.heute.mengenFuer(shake1)[kollagen.id], 50);
      // Die geplante Menge bleibt, ebenso die Vorlage.
      expect(shake1.mengen[kollagen.id], 60);
      expect(
        z.daten.vorlage
            .firstWhere((e) => e.name == 'Shake 1')
            .mengen[kollagen.id],
        60,
      );
    });

    test('zurücksetzen nimmt wieder die geplanten', () {
      final z = mitZutaten();
      final shake1 = z.heute.plan.firstWhere((e) => e.name == 'Shake 1');
      z.istMengeSetzen(shake1.id, z.zutaten.first.id, 50);
      z.istMengenZuruecksetzen(shake1.id);
      expect(z.kalorienHeute, closeTo(3 * 387, 0.01));
    });
  });

  group('In der Heute-Ansicht', () {
    testWidgets('Ist-Mengen aufklappen, eintragen, Kalorien rechnen neu', (
      tester,
    ) async {
      handyGross(tester);
      final z = mitZutaten();
      // Elektrolyte erledigt, damit Shake 1 als Nächstes dran ist.
      z.abhaken(z.sortierterPlan(z.heute).first.id, erledigt: true);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));

      expect(find.text('ALS NÄCHSTES · 07:45'), findsOneWidget);
      await tester.tap(find.text('Ist-Mengen anpassen ▾'));
      await tester.pumpAndSettle();

      expect(find.text('Dieser Shake: 387 kcal'), findsOneWidget);
      expect(
        find.text('Heute gesamt: 1.161 kcal von 1.400 kcal'),
        findsOneWidget,
      );

      await tester.enterText(find.widgetWithText(TextField, '60'), '50');
      await tester.pump();

      expect(
        find.text('Dieser Shake: 351 kcal (geplant 387 kcal)'),
        findsOneWidget,
      );
      expect(
        find.text('Heute gesamt: 1.125 kcal von 1.400 kcal'),
        findsOneWidget,
      );

      await tester.tap(find.text('Geplante Mengen nehmen'));
      await tester.pumpAndSettle();
      expect(find.text('Dieser Shake: 387 kcal'), findsOneWidget);
      expect(find.widgetWithText(TextField, '60'), findsOneWidget);
    });

    testWidgets('Ohne Zutaten gibt es einen Weg, sie anzulegen', (
      tester,
    ) async {
      handyGross(tester);
      final z = AppZustand(
        testDaten(angelegtAm: morgens, einrichtungFertig: true),
        uhr: () => morgens,
      );
      z.abhaken(z.sortierterPlan(z.heute).first.id, erledigt: true);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));

      await tester.tap(find.text('Ist-Mengen anpassen ▾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zutaten anlegen'));
      await tester.pumpAndSettle();
      expect(find.text('Deine Zutaten'), findsOneWidget);

      // Das Grundrezept steht schon da, nur die kcal fehlen noch.
      expect(find.text('Kollagenhydrolysat'), findsOneWidget);
      expect(find.text('Maltodextrin'), findsOneWidget);
      expect(find.text('MCT-Öl'), findsOneWidget);
      expect(find.text('Speichern'), findsOneWidget);
      final kcalFelder = find.widgetWithText(TextField, 'kcal pro 100 g');
      expect(kcalFelder, findsNWidgets(3));
      for (final (i, kcal) in ['360', '380', '900'].indexed) {
        await tester.enterText(kcalFelder.at(i), kcal);
      }
      await tester.pump();
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();

      expect(z.zutaten.map((e) => e.name), [
        'Kollagenhydrolysat',
        'Maltodextrin',
        'MCT-Öl',
      ]);
      expect(z.zutaten.first.kcalPro100g, 360);
      // Mengen im gleichen Verhältnis wie im Grundrezept, passend zum Ziel.
      expect(kalorien(z.rezeptProShake, z.zutaten) * 3, closeTo(1400, 10));
      // Jetzt erscheint das Feld für die Menge.
      expect(find.text('Kollagenhydrolysat'), findsOneWidget);
    });

    testWidgets('Geplante Mengen im Shake-Fenster eintragen', (tester) async {
      handyGross(tester);
      final z = mitZutaten();
      await tester.pumpWidget(ElementalDailyApp(zustand: z));

      await tester.tap(find.text('Shake 2'));
      await tester.pumpAndSettle();
      expect(find.text('Geplante Mengen'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, '45'), '40');
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();

      final shake2 = z.heute.plan.firstWhere((e) => e.name == 'Shake 2');
      expect(shake2.mengen[z.zutaten.last.id], 40);
    });
  });
}
