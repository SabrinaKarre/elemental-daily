import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/daten/planung.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

List<String> zeiten(List<PlanEintrag> plan) =>
    plan.map((e) => '${e.uhrzeit} ${e.name}').toList();

final morgens = DateTime(2026, 11, 2, 7, 0);

void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

void main() {
  group('Shakes verteilen', () {
    test('von 3 auf 2: erster und letzter bleiben, Binder rücken mit', () {
      expect(zeiten(shakesVerteilen(grundvorlage(), 2)), [
        '07:30 Elektrolyte',
        '07:45 Shake 1',
        '11:15 Binder 1',
        '17:45 Shake 2',
        '21:15 Binder 2',
        '22:00 Elektrolyte',
      ]);
    });

    test('von 3 auf 4: gleichmäßig dazwischen, neuer Shake heißt Shake 4', () {
      expect(zeiten(shakesVerteilen(grundvorlage(), 4)), [
        '07:30 Elektrolyte',
        '07:45 Shake 1',
        '11:05 Shake 2',
        '11:15 Binder 1',
        '14:25 Shake 3',
        '17:45 Shake 4',
        '17:55 Binder 2',
        '22:00 Elektrolyte',
      ]);
    });

    test('neue Shakes übernehmen Hinweis und Mengen vom ersten', () {
      final plan = grundvorlage();
      plan[1].mengen = {'kollagen': 60};
      final neu = shakesVerteilen(
        plan,
        4,
      ).firstWhere((e) => e.name == 'Shake 4');
      expect(neu.hinweis, 'Langsam trinken');
      expect(neu.mengen, {'kollagen': 60});
    });

    test('eigene Shake-Namen bleiben', () {
      final plan = grundvorlage();
      plan[1].name = 'Frühstücks-Shake';
      final neu = shakesVerteilen(plan, 2);
      expect(
        neu.where((e) => e.art == EintragArt.shake).first.name,
        'Frühstücks-Shake',
      );
    });

    test('der alte Plan bleibt unverändert', () {
      final plan = grundvorlage();
      shakesVerteilen(plan, 2);
      expect(plan.length, 7);
      expect(plan[3].uhrzeit, '12:45');
    });
  });

  group('Mengen anpassen', () {
    final kollagen = Zutat(id: 'k', name: 'Kollagen', kcalPro100g: 360);
    final malto = Zutat(id: 'm', name: 'Maltodextrin', kcalPro100g: 380);

    test('im gleichen Verhältnis, auf halbe Gramm gerundet', () {
      // 60 g + 45 g = 387 kcal, Ziel 1400 / 3 Shakes ≈ 466,7 kcal
      final neu = rezeptAnpassen(
        {'k': 60, 'm': 45},
        [kollagen, malto],
        1400 / 3,
      );
      expect(neu, {'k': 72.5, 'm': 54.5});
      expect(kalorien(neu, [kollagen, malto]), closeTo(1400 / 3, 3));
    });

    test('alle Shakes bekommen dasselbe Rezept', () {
      final plan = grundvorlage();
      mengenAnsZielAnpassen(
        plan,
        [kollagen, malto],
        1200,
        rezept: {'k': 60, 'm': 45},
      );
      final shakes = plan.where((e) => e.art == EintragArt.shake);
      for (final s in shakes) {
        expect(kalorien(s.mengen, [kollagen, malto]), closeTo(400, 3));
      }
    });

    test('ohne Mengen passiert nichts', () {
      final plan = grundvorlage();
      mengenAnsZielAnpassen(plan, [kollagen, malto], 1200);
      expect(plan.every((e) => e.mengen.isEmpty), isTrue);
    });
  });

  group('Einstellungen im Zustand', () {
    AppZustand mitRezept() {
      final z = AppZustand(
        AppDaten(angelegtAm: morgens, einrichtungFertig: true),
        uhr: () => morgens,
      );
      z.rezeptSpeichern(
        [Zutat(id: 'k', name: 'Kollagen', kcalPro100g: 360)],
        {'k': 100},
      );
      return z;
    }

    test(
      'Shakes pro Tag ändert Vorlage und heute, solange nichts erledigt ist',
      () {
        final z = mitRezept();
        z.befindenAendern(
          (b) => b.energie = 2,
        ); // heute existiert, nichts erledigt
        z.einstellungenAendern(shakesProTag: 2);
        expect(
          z.daten.vorlage.where((e) => e.art == EintragArt.shake).length,
          2,
        );
        expect(z.heute.plan.where((e) => e.art == EintragArt.shake).length, 2);
        // 1400 kcal auf 2 Shakes = 700 kcal je Shake
        final shake = z.heute.plan.firstWhere((e) => e.art == EintragArt.shake);
        expect(kalorien(shake.mengen, z.zutaten), closeTo(700, 3));
      },
    );

    test('hat heute schon begonnen, gilt die Änderung erst ab morgen', () {
      final z = mitRezept();
      z.abhaken(z.heute.plan.first.id, erledigt: true);
      z.einstellungenAendern(tagesziel: 1200);
      expect(z.heuteBegonnen, isTrue);
      final heuteShake = z.heute.plan.firstWhere(
        (e) => e.art == EintragArt.shake,
      );
      final vorlageShake = z.daten.vorlage.firstWhere(
        (e) => e.art == EintragArt.shake,
      );
      expect(kalorien(heuteShake.mengen, z.zutaten), closeTo(1400 / 3, 3));
      expect(kalorien(vorlageShake.mengen, z.zutaten), closeTo(400, 3));
    });

    test('neuer Durchgang: heute ist wieder Tag 1, alte Tage bleiben', () {
      var zeit = morgens;
      final z = AppZustand(
        AppDaten(angelegtAm: zeit, einrichtungFertig: true),
        uhr: () => zeit,
      );
      z.abhaken(z.heute.plan.first.id, erledigt: true);
      zeit = zeit.add(const Duration(days: 4));
      expect(z.heuteTagNummer, 5);

      z.neuenDurchgangStarten();
      expect(z.heuteTagNummer, 1);
      expect(z.daten.durchgaenge.length, 2);
      expect(z.daten.tage.containsKey('2026-11-02'), isTrue);
    });
  });

  group('Einrichtungsassistent', () {
    testWidgets('kommt beim ersten Start und richtet alles ein', (
      tester,
    ) async {
      handyGross(tester);
      final z = AppZustand(AppDaten(angelegtAm: morgens), uhr: () => morgens);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));

      expect(find.text('Hallo, ich bin Bakti!'), findsOneWidget);
      await tester.tap(find.text('Los geht’s'));
      await tester.pumpAndSettle();

      // Heute ist Tag 3
      expect(find.text('Welcher Diät-Tag ist heute?'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Mehr'));
      await tester.tap(find.bySemanticsLabel('Mehr'));
      await tester.pump();
      expect(find.text('Tag 3'), findsOneWidget);
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();

      // 2 Shakes
      await tester.tap(find.bySemanticsLabel('2 Shakes'));
      await tester.pump();
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();

      // Zutaten
      await tester.enterText(
        find.widgetWithText(TextField, 'Produkt'),
        'Kollagen',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'kcal pro 100 g'),
        '360',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'g pro Shake'),
        '100',
      );
      await tester.pump();
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();

      expect(find.text('Soll ich dich erinnern?'), findsOneWidget);
      await tester.tap(find.text('Ja, gern'));
      await tester.pumpAndSettle();

      expect(find.text('Alles bereit!'), findsOneWidget);
      await tester.tap(find.text('Zu meinem Tag'));
      await tester.pumpAndSettle();

      expect(find.text('Tag 3'), findsOneWidget);
      expect(z.daten.einrichtungFertig, isTrue);
      expect(z.durchgang.start, '2026-10-31');
      expect(z.daten.einstellungen.shakesProTag, 2);
      final shake = z.daten.vorlage.firstWhere(
        (e) => e.art == EintragArt.shake,
      );
      expect(kalorien(shake.mengen, z.zutaten), closeTo(700, 3));
    });

    testWidgets('Zutaten lassen sich überspringen', (tester) async {
      handyGross(tester);
      final z = AppZustand(AppDaten(angelegtAm: morgens), uhr: () => morgens);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      for (final knopf in ['Los geht’s', 'Weiter', 'Weiter']) {
        await tester.tap(find.text(knopf));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Später in den Einstellungen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lieber nicht'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zu meinem Tag'));
      await tester.pumpAndSettle();
      expect(find.text('Tag 1'), findsOneWidget);
      expect(z.zutaten, isEmpty);
    });
  });

  group('Leiste und Einstellungen', () {
    testWidgets('zu den Einstellungen wechseln und Shakes ändern', (
      tester,
    ) async {
      handyGross(tester);
      final z = AppZustand(
        AppDaten(angelegtAm: morgens, einrichtungFertig: true),
        uhr: () => morgens,
      );
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      expect(find.text('0/7'), findsOneWidget);

      await tester.tap(find.text('Einstellungen'));
      await tester.pumpAndSettle();
      expect(find.text('Meine Zutaten'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('4 Shakes'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Gilt schon ab heute'), findsOneWidget);

      await tester.tap(find.text('Heute'));
      await tester.pumpAndSettle();
      expect(find.text('0/8'), findsOneWidget);
    });
  });
}
