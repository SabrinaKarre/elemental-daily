import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

final morgens = DateTime(2026, 11, 2, 7, 0);

AppZustand neuerZustand() => AppZustand(
  testDaten(angelegtAm: morgens, einrichtungFertig: true),
  uhr: () => morgens,
);

/// Test-Bildschirm so hoch wie ein Handy, damit alles sichtbar ist.
void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

List<String> zeiten(AppZustand z) =>
    z.sortierterPlan(z.heute).map((e) => '${e.uhrzeit} ${e.name}').toList();

void main() {
  group('Plan von heute ändern', () {
    test('Uhrzeit ändern schiebt alle späteren Einträge mit', () {
      final z = neuerZustand();
      final binder1 = z.heute.plan.firstWhere((e) => e.name == 'Binder 1');
      // 11:15 → 11:45, also 30 Minuten später
      z.uhrzeitAendern(binder1.id, 11 * 60 + 45);

      expect(zeiten(z), [
        '07:30 Elektrolyte',
        '07:45 Shake 1',
        '11:45 Binder 1',
        '13:15 Shake 2',
        '16:45 Binder 2',
        '18:15 Shake 3',
        '22:30 Elektrolyte',
      ]);
    });

    test('auch früher verschieben geht', () {
      final z = neuerZustand();
      final shake1 = z.heute.plan.firstWhere((e) => e.name == 'Shake 1');
      z.uhrzeitAendern(shake1.id, 7 * 60 + 35);
      expect(zeiten(z)[2], '11:05 Binder 1');
    });

    test('nichts rutscht über Mitternacht', () {
      final z = neuerZustand();
      final shake3 = z.heute.plan.firstWhere((e) => e.name == 'Shake 3');
      z.uhrzeitAendern(shake3.id, 23 * 60);
      expect(zeiten(z).last, '23:59 Elektrolyte');
    });

    test('Änderungen gelten nur für heute, bis sie Vorlage werden', () {
      final z = neuerZustand();
      final neu = PlanEintrag(
        art: EintragArt.eigener,
        name: 'Ingwertee',
        minuten: 10 * 60 + 30,
      );
      z.eintragSpeichern(neu);

      expect(z.heute.plan.length, 8);
      expect(z.daten.vorlage.length, 7);
      expect(z.heuteWeichtVonVorlageAb, isTrue);

      z.alsVorlageSpeichern();
      expect(z.daten.vorlage.length, 8);
      expect(z.heuteWeichtVonVorlageAb, isFalse);
    });

    test('Löschen und Rückgängig bringt Eintrag und Häkchen zurück', () {
      final z = neuerZustand();
      final shake1 = z.heute.plan.firstWhere((e) => e.name == 'Shake 1');
      z.abhaken(shake1.id, erledigt: true);

      final geloescht = z.eintragLoeschen(shake1.id);
      expect(z.heute.plan.length, 6);

      z.eintragSpeichern(geloescht);
      expect(z.heute.plan.length, 7);
      expect(z.heute.erledigt, contains(shake1.id));
    });

    test('Löschen des letzten offenen Eintrags schließt den Tag ab', () {
      final z = neuerZustand();
      final plan = z.sortierterPlan(z.heute);
      for (final e in plan.take(6)) {
        z.abhaken(e.id, erledigt: true);
      }
      expect(z.heute.abgeschlossen, isFalse);
      z.eintragLoeschen(plan.last.id);
      expect(z.heute.abgeschlossen, isTrue);
    });
  });

  group('In der Heute-Ansicht', () {
    testWidgets('Zeile antippen, umbenennen, speichern', (tester) async {
      handyGross(tester);
      final z = neuerZustand();
      await tester.pumpWidget(ElementalDailyApp(zustand: z));

      await tester.tap(find.text('Binder 1'));
      await tester.pumpAndSettle();
      expect(find.text('Eintrag bearbeiten'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Binder 1'),
        'Aktivkohle',
      );
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();

      expect(find.text('Aktivkohle'), findsOneWidget);
      expect(find.text('Als Vorlage speichern'), findsOneWidget);
      expect(z.daten.vorlage.any((e) => e.name == 'Aktivkohle'), isFalse);

      await tester.tap(find.text('Als Vorlage speichern'));
      await tester.pumpAndSettle();
      expect(z.daten.vorlage.any((e) => e.name == 'Aktivkohle'), isTrue);
      expect(find.text('Als Vorlage speichern'), findsNothing);
    });

    testWidgets('Plus-Knopf fügt eine neue Zeile ein', (tester) async {
      final z = neuerZustand();
      await tester.pumpWidget(ElementalDailyApp(zustand: z));

      // Der zweite Plus-Knopf in der Liste liegt zwischen den Elektrolyten
      // um 07:30 und Shake 1 (der erste liegt vor den Elektrolyten).
      await tester.tap(find.bySemanticsLabel('Zeile einfügen').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Neuer Eintrag'), findsOneWidget);

      // Ohne Name lässt sich nicht speichern.
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      expect(find.text('Neuer Eintrag'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Ingwertee');
      await tester.pump();
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();

      final tee = z.heute.plan.firstWhere((e) => e.name == 'Ingwertee');
      // Mitte zwischen 07:30 und 07:45, auf 5 Minuten gerundet.
      expect(tee.uhrzeit, anyOf('07:35', '07:40'));
      expect(tee.art, EintragArt.eigener);
      expect(find.text('Ingwertee'), findsOneWidget);
    });

    testWidgets('Zeile löschen und rückgängig machen', (tester) async {
      handyGross(tester);
      final z = neuerZustand();
      await tester.pumpWidget(ElementalDailyApp(zustand: z));

      await tester.tap(find.text('Shake 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zeile löschen'));
      await tester.pumpAndSettle();

      expect(find.text('Shake 2'), findsNothing);
      expect(find.text('0/6'), findsOneWidget);

      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(find.text('Shake 2'), findsOneWidget);
      expect(find.text('0/7'), findsOneWidget);
    });
  });
}
