import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/heute/bakti_spruch.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

AppZustand zustandUm(DateTime zeit) => AppZustand(
  testDaten(angelegtAm: zeit, einrichtungFertig: true),
  uhr: () => zeit,
);

void main() {
  final morgens = DateTime(2026, 11, 2, 7, 0);

  testWidgets('Heute zeigt Tag 1, Ring und den ersten Eintrag als Nächstes', (
    tester,
  ) async {
    await tester.pumpWidget(ElementalDailyApp(zustand: zustandUm(morgens)));

    expect(find.text('Tag 1'), findsOneWidget);
    expect(find.text('0/7'), findsOneWidget);
    expect(find.text('ALS NÄCHSTES · 07:30'), findsOneWidget);
    expect(find.text('Guten Morgen'), findsOneWidget);
  });

  testWidgets('Erledigt hakt ab, Zurück nimmt es zurück', (tester) async {
    final zustand = zustandUm(morgens);
    await tester.pumpWidget(ElementalDailyApp(zustand: zustand));

    await tester.tap(find.text('Erledigt'));
    await tester.pumpAndSettle();
    expect(find.text('1/7'), findsOneWidget);
    expect(find.text('1 erledigt'), findsOneWidget);
    expect(find.text('ALS NÄCHSTES · 07:45'), findsOneWidget);
    expect(zustand.daten.tage.containsKey('2026-11-02'), isTrue);

    await tester.tap(find.text('1 erledigt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zurück'));
    await tester.pumpAndSettle();
    expect(find.text('0/7'), findsOneWidget);
    expect(find.text('ALS NÄCHSTES · 07:30'), findsOneWidget);
  });

  testWidgets('Alles erledigt: Tag geschafft und abgeschlossen', (
    tester,
  ) async {
    final zustand = zustandUm(morgens);
    await tester.pumpWidget(ElementalDailyApp(zustand: zustand));

    for (var i = 0; i < 7; i++) {
      await tester.tap(find.text('Erledigt'));
      await tester.pumpAndSettle();
    }
    expect(find.text('7/7'), findsOneWidget);
    expect(find.text('Tag geschafft!'), findsOneWidget);
    expect(find.text('Erledigt'), findsNothing);
    expect(zustand.heute.abgeschlossen, isTrue);
  });

  testWidgets('Einzelne Zeile in der Liste abhaken', (tester) async {
    await tester.pumpWidget(ElementalDailyApp(zustand: zustandUm(morgens)));

    await tester.tap(find.bySemanticsLabel('Binder 1 abhaken'));
    await tester.pumpAndSettle();
    expect(find.text('1/7'), findsOneWidget);
    // Elektrolyte bleiben als Nächstes stehen.
    expect(find.text('ALS NÄCHSTES · 07:30'), findsOneWidget);
  });

  testWidgets('Abends kein Trost-Spruch, solange der Tag noch läuft', (
    tester,
  ) async {
    // 21:45, der letzte Eintrag ist um 22:00. Er wird zuerst abgehakt.
    final zustand = zustandUm(DateTime(2026, 11, 2, 21, 45));
    await tester.pumpWidget(ElementalDailyApp(zustand: zustand));
    final letzter = zustand.sortierterPlan(zustand.heute).last;
    zustand.abhaken(letzter.id, erledigt: true);
    await tester.pumpAndSettle();
    expect(find.textContaining('völlig okay'), findsNothing);

    // Um 23:30 ist der Tag vorbei, dann darf Bakti trösten.
    final spaet = zustandUm(DateTime(2026, 11, 2, 23, 30));
    await tester.pumpWidget(ElementalDailyApp(zustand: spaet));
    await tester.pumpAndSettle();
    expect(find.textContaining('völlig okay'), findsOneWidget);
  });

  group('Bakti sagt', () {
    String text(int erledigt, {bool vorbei = false}) =>
        baktiSpruch(erledigt: erledigt, gesamt: 8, allesVorbei: vorbei).text;

    test('passend zum Fortschritt', () {
      expect(text(0), contains('sanft starten'));
      expect(text(1), 'Der Anfang ist gemacht!');
      expect(text(4), contains('Halber Tag'));
      expect(text(7), contains('Nur noch einer'));
      expect(
        baktiSpruch(erledigt: 8, gesamt: 8, allesVorbei: false).titel,
        'Tag geschafft!',
      );
    });

    test('abends tröstend, wenn nicht alles geklappt hat', () {
      expect(text(5, vorbei: true), contains('völlig okay'));
    });
  });

  test('Der neue Tag nimmt die Vorlage, alte Tage behalten ihren Plan', () {
    var zeit = morgens;
    final zustand = AppZustand(
      testDaten(angelegtAm: zeit, einrichtungFertig: true),
      uhr: () => zeit,
    );
    zustand.abhaken(zustand.heute.plan.first.id, erledigt: true);

    zustand.daten.vorlage.removeLast();
    zeit = zeit.add(const Duration(days: 1));

    expect(zustand.heuteTagNummer, 2);
    expect(zustand.heute.plan.length, 6);
    expect(zustand.heute.erledigt, isEmpty);
    expect(zustand.tag('2026-11-02').plan.length, 7);
  });
}
