import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/erinnerungen/erinnerungs_plan.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

final morgens = DateTime(2026, 11, 2, 5, 0);

void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

/// Klickt durch den Assistenten bis zu den Zutaten, mit [aminos] als
/// Antwort auf die Aminosäuren-Frage.
Future<void> bisZutaten(WidgetTester tester, String aminos) async {
  await tester.tap(find.text('Los geht’s'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Weiter'));
  await tester.pumpAndSettle();
  expect(find.text('Welche Aminosäuren nimmst du dazu?'), findsOneWidget);
  await tester.tap(find.text(aminos));
  await tester.pump();
  await tester.tap(find.text('Weiter'));
  await tester.pumpAndSettle();
}

void main() {
  group('Voreinstellungen', () {
    test('2000 kcal, keine Ruhezeit, Tagesablauf aus dem Guide', () {
      final d = AppDaten(angelegtAm: morgens);
      expect(d.einstellungen.tagesziel, 2000);
      expect(d.einstellungen.shakesProTag, 3);
      expect(d.einstellungen.ruhezeitAn, isFalse);
      expect(d.einstellungen.inRuhezeit(23 * 60 + 30), isFalse);
      expect(d.einstellungen.aminosaeuren, Aminosaeuren.keine);
      expect(d.vorlage.map((e) => '${e.uhrzeit} ${e.name}'), [
        '06:00 Elektrolyte + Biofilmlöser',
        '06:15 Shake 1',
        '10:15 Binder 1',
        '12:15 Shake 2',
        '16:15 Binder 2',
        '18:15 Shake 3',
        '21:00 Elektrolyte + Biofilmlöser',
      ]);
      expect(d.vorlage[1].hinweis, 'Schluckweise über 2 h trinken');
      expect(d.vorlage[2].hinweis, 'Mit einem Glas Wasser nehmen');
    });

    test('Grundrezept ohne Markennamen, ca. 670 kcal pro Shake', () {
      expect(grundrezept.map((z) => '${z.gramm.round()} g ${z.name}'), [
        '70 g Kollagenhydrolysat',
        '55 g Maltodextrin',
        '20 g MCT-Öl',
      ]);
    });

    test('alte Dateien behalten ihre Ruhezeit, Aminosäuren fehlen', () {
      final json = AppDaten(angelegtAm: morgens).toJson();
      (json['einstellungen'] as Map<String, dynamic>)
        ..remove('ruhezeitAn')
        ..remove('aminosaeuren');
      final e = AppDaten.fromJson(json).einstellungen;
      expect(e.ruhezeitAn, isTrue);
      expect(e.aminosaeuren, Aminosaeuren.keine);
    });
  });

  group('EAA-Presslinge', () {
    test('Anzahl pro Shake passt sich dem Tagesziel an', () {
      int anzahl(int ziel, [int shakes = 3]) => presslingeProShake(
        Einstellungen(tagesziel: ziel, shakesProTag: shakes),
      );
      expect(anzahl(2000), 4); // 12 am Tag wie im Guide
      expect(anzahl(1700), 3); // etwa 10 am Tag
      expect(anzahl(2500), 5); // etwa 14 bis 15 am Tag
      expect(anzahl(2000, 2), 6);
    });

    test('stehen nur bei Presslingen am Shake, auch in der Erinnerung', () {
      final z = AppZustand(
        AppDaten(angelegtAm: morgens, einrichtungFertig: true),
        uhr: () => morgens,
      );
      final shake = z.heute.plan.firstWhere((e) => e.name == 'Shake 1');
      final binder = z.heute.plan.firstWhere((e) => e.name == 'Binder 1');
      final e = z.daten.einstellungen;
      expect(zusatzHinweis(shake, e), isNull);

      z.einstellungenAendern(aminosaeuren: Aminosaeuren.presslinge);
      expect(
        hinweisMitZusatz(shake, e),
        'Schluckweise über 2 h trinken · + 4 EAA-Presslinge',
      );
      expect(zusatzHinweis(binder, e), isNull);
      final erinnerung = erinnerungenBerechnen(
        z.daten,
        z.jetzt,
      ).firstWhere((r) => r.titel == 'Zeit für Shake 1');
      expect(erinnerung.text, contains('+ 4 EAA-Presslinge'));

      z.einstellungenAendern(tagesziel: 2500);
      expect(zusatzHinweis(shake, e), '+ 5 EAA-Presslinge');
    });
  });

  group('Einrichtungsassistent', () {
    testWidgets('Presslinge: Grundrezept, kcal eintragen, Hinweis am Shake', (
      tester,
    ) async {
      handyGross(tester);
      final z = AppZustand(AppDaten(angelegtAm: morgens), uhr: () => morgens);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      expect(find.text('2.000 kcal'), findsNothing); // erst auf Seite 3
      await tester.tap(find.text('Los geht’s'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();
      expect(find.text('2.000 kcal'), findsOneWidget);
      await tester.tap(find.text('EAA-Presslinge'));
      await tester.pump();
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();

      // Grundrezept steht da, ohne kcal geht es nicht weiter.
      expect(find.textContaining('Grundrezept für 2000 kcal'), findsOneWidget);
      expect(find.text('Kollagenhydrolysat'), findsOneWidget);
      expect(find.text('70'), findsOneWidget);
      final weiter = find.widgetWithText(FilledButton, 'Weiter');
      expect(tester.widget<FilledButton>(weiter).onPressed, isNull);

      final kcalFelder = find.widgetWithText(TextField, 'kcal pro 100 g');
      for (final (i, kcal) in ['360', '380', '900'].indexed) {
        await tester.enterText(kcalFelder.at(i), kcal);
      }
      await tester.pump();
      await tester.tap(weiter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lieber nicht'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zu meinem Tag'));
      await tester.pumpAndSettle();

      expect(z.daten.einstellungen.aminosaeuren, Aminosaeuren.presslinge);
      expect(z.zutaten.map((e) => e.name), [
        'Kollagenhydrolysat',
        'Maltodextrin',
        'MCT-Öl',
      ]);
      expect(z.kalorienHeute, closeTo(2000, 10));
      expect(
        find.text('Schluckweise über 2 h trinken · + 4 EAA-Presslinge'),
        findsWidgets,
      );
    });

    testWidgets('SMAP-Pulver kommt als Zutat ins Rezept', (tester) async {
      handyGross(tester);
      final z = AppZustand(AppDaten(angelegtAm: morgens), uhr: () => morgens);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      await bisZutaten(tester, 'SMAP-Pulver');

      expect(find.text('SMAP'), findsOneWidget);
      final kcalFelder = find.widgetWithText(TextField, 'kcal pro 100 g');
      expect(kcalFelder, findsNWidgets(4));
      for (final (i, kcal) in ['360', '380', '900', '400'].indexed) {
        await tester.enterText(kcalFelder.at(i), kcal);
      }
      await tester.enterText(
        find.widgetWithText(TextField, 'g pro Shake').last,
        '10',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Weiter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lieber nicht'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zu meinem Tag'));
      await tester.pumpAndSettle();

      expect(z.daten.einstellungen.aminosaeuren, Aminosaeuren.smap);
      expect(z.zutaten.last.name, 'SMAP');
      expect(z.rezeptProShake[z.zutaten.last.id], greaterThan(0));
      expect(find.textContaining('EAA-Presslinge'), findsNothing);
    });
  });

  group('Einstellungen', () {
    testWidgets('Ruhezeit lässt sich einschalten, Aminosäuren ändern', (
      tester,
    ) async {
      handyGross(tester);
      final z = AppZustand(
        AppDaten(angelegtAm: morgens, einrichtungFertig: true),
        uhr: () => morgens,
      );
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      await tester.tap(find.text('Einstellungen'));
      await tester.pumpAndSettle();

      expect(find.text('Ruhezeit'), findsOneWidget);
      expect(find.text('23:00'), findsNothing);
      await tester.tap(find.text('Ruhezeit'));
      await tester.pumpAndSettle();
      expect(z.daten.einstellungen.ruhezeitAn, isTrue);
      expect(find.text('23:00'), findsOneWidget);

      await tester.tap(find.text('EAA-Presslinge'));
      await tester.pumpAndSettle();
      expect(z.daten.einstellungen.aminosaeuren, Aminosaeuren.presslinge);
      expect(find.textContaining('„+ 4 EAA-Presslinge“'), findsOneWidget);
    });
  });
}
