import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/erinnerungen/benachrichtigungen.dart';
import 'package:elemental_daily/erinnerungen/erinnerungs_plan.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

final morgens = DateTime(2026, 11, 2, 7, 0);

void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

/// Attrappe statt echter Handy-Benachrichtigungen.
class TestBenachrichtigungen implements Benachrichtigungen {
  bool erlaubtWert = false;
  int gefragt = 0;
  int geplant = 0;

  @override
  void neuPlanen(AppDaten daten) => geplant++;
  @override
  Future<bool> erlaubt() async => erlaubtWert;
  @override
  Future<bool> erlauben() async {
    gefragt++;
    return erlaubtWert;
  }

  @override
  Future<bool> puenktlichErlaubt() async => true;
  @override
  Future<void> puenktlichErlauben() async {}
  @override
  Future<void> einstellungenOeffnen() async {}
}

AppZustand neuerZustand({DateTime? jetzt, Benachrichtigungen? b}) {
  final zeit = jetzt ?? morgens;
  return AppZustand(
    testDaten(angelegtAm: zeit, einrichtungFertig: true),
    benachrichtigungen: b,
    uhr: () => zeit,
  );
}

List<String> heutige(AppZustand z) => erinnerungenBerechnen(z.daten, z.jetzt)
    .where((e) => e.datum == z.heuteDatum)
    .map((e) => '${e.zeit.hour}:${e.zeit.minute} ${e.titel}')
    .toList();

void main() {
  group('Erinnerungen berechnen', () {
    test('kommen für alle offenen Zeilen von heute, mit Bakti-Text', () {
      final z = neuerZustand();
      expect(heutige(z), [
        '7:30 Zeit für Elektrolyte',
        '7:45 Zeit für Shake 1',
        '11:15 Zeit für Binder 1',
        '12:45 Zeit für Shake 2',
        '16:15 Zeit für Binder 2',
        '17:45 Zeit für Shake 3',
        '22:0 Zeit für Elektrolyte',
      ]);
      final shake2 = erinnerungenBerechnen(
        z.daten,
        z.jetzt,
      ).firstWhere((e) => e.titel == 'Zeit für Shake 2');
      expect(shake2.text, 'Bakti wartet schon. Langsam trinken');
    });

    test('nichts Vergangenes, nichts Abgehaktes', () {
      final z = neuerZustand(jetzt: DateTime(2026, 11, 2, 12, 0));
      final binder1 = z.heute.plan.firstWhere((e) => e.name == 'Binder 1');
      final shake2 = z.heute.plan.firstWhere((e) => e.name == 'Shake 2');
      z.abhaken(shake2.id, erledigt: true);
      expect(heutige(z), [
        '16:15 Zeit für Binder 2',
        '17:45 Zeit für Shake 3',
        '22:0 Zeit für Elektrolyte',
      ]);
      expect(heutige(z).join(), isNot(contains(binder1.name)));
    });

    test(
      'eigene Einträge erinnern von Haus aus nicht, abschaltbar pro Zeile',
      () {
        final z = neuerZustand();
        z.eintragSpeichern(
          PlanEintrag(art: EintragArt.eigener, name: 'Tee', minuten: 9 * 60),
        );
        expect(heutige(z).join(), isNot(contains('Tee')));

        final shake1 = z.heute.plan.firstWhere((e) => e.name == 'Shake 1');
        z.eintragSpeichern(shake1.kopie()..erinnern = false);
        expect(heutige(z).join(), isNot(contains('Shake 1')));
        // Die Einstellung gehört zur Zeile und geht in die Vorlage.
        expect(z.heuteWeichtVonVorlageAb, isTrue);
        z.alsVorlageSpeichern();
        final morgen = erinnerungenBerechnen(
          z.daten,
          z.jetzt,
        ).where((e) => e.datum == '2026-11-03').map((e) => e.titel);
        expect(morgen, isNot(contains('Zeit für Shake 1')));
      },
    );

    test('wandern mit, wenn Uhrzeiten verschoben werden', () {
      final z = neuerZustand();
      final shake1 = z.heute.plan.firstWhere((e) => e.name == 'Shake 1');
      z.uhrzeitAendern(shake1.id, 8 * 60 + 15);
      expect(heutige(z).take(4), [
        '7:30 Zeit für Elektrolyte',
        '8:15 Zeit für Shake 1',
        '11:45 Zeit für Binder 1',
        '13:15 Zeit für Shake 2',
      ]);
    });

    test('Ruhezeit: auch über Mitternacht, in den Einstellungen änderbar', () {
      final z = neuerZustand();
      final e = z.daten.einstellungen;
      expect(e.inRuhezeit(23 * 60), isTrue);
      expect(e.inRuhezeit(3 * 60), isTrue);
      expect(e.inRuhezeit(7 * 60), isFalse);
      expect(e.inRuhezeit(22 * 60 + 59), isFalse);

      z.einstellungenAendern(ruheVon: 21 * 60 + 30, ruheBis: 8 * 60);
      expect(heutige(z), isNot(contains('7:30 Zeit für Elektrolyte')));
      expect(heutige(z), isNot(contains('22:0 Zeit für Elektrolyte')));
      expect(heutige(z).first, '11:15 Zeit für Binder 1');
    });

    test('Hauptschalter aus oder Diät abgeschlossen: keine Erinnerungen', () {
      final z = neuerZustand();
      z.einstellungenAendern(erinnerungenAn: false);
      expect(erinnerungenBerechnen(z.daten, z.jetzt), isEmpty);
      z.einstellungenAendern(erinnerungenAn: true);
      expect(erinnerungenBerechnen(z.daten, z.jetzt), isNotEmpty);
      z.diaetAbschliessen('');
      expect(erinnerungenBerechnen(z.daten, z.jetzt), isEmpty);
    });

    test('eine Woche im Voraus, mit festen Nummern je Tag und Zeile', () {
      final z = neuerZustand();
      final alle = erinnerungenBerechnen(z.daten, z.jetzt);
      expect(alle.map((e) => e.datum).toSet(), hasLength(erinnerungsTage));
      expect(alle.map((e) => e.nummer).toSet(), hasLength(alle.length));
      expect(
        alle.first.nummer,
        erinnerungenBerechnen(z.daten, z.jetzt).first.nummer,
      );
    });

    test('Zusatz lässt sich wieder lesen, Später rückt 15 Minuten', () {
      final z = neuerZustand();
      final erste = erinnerungenBerechnen(z.daten, z.jetzt).first;
      final gelesen = Erinnerung.ausZusatz(erste.zusatz)!;
      expect(gelesen.eintragId, erste.eintragId);
      expect(gelesen.titel, erste.titel);
      final spaeter = gelesen.spaeterAb(DateTime(2026, 11, 2, 7, 31));
      expect(spaeter.zeit, DateTime(2026, 11, 2, 7, 46));
      expect(spaeter.nummer, isNot(erste.nummer));
      expect(spaeterNochGueltig(z.daten, spaeter), isTrue);
      z.abhaken(erste.eintragId, erledigt: true);
      expect(spaeterNochGueltig(z.daten, spaeter), isFalse);
      expect(Erinnerung.ausZusatz('kaputt'), isNull);
    });
  });

  group('Abhaken aus der Benachrichtigung', () {
    test('zählt wie in der App und lässt Bakti hüpfen', () {
      final z = neuerZustand();
      final shake1 = z.heute.plan.firstWhere((e) => e.name == 'Shake 1');
      z.ausBenachrichtigungAbhaken(z.heuteDatum, shake1.id);
      expect(z.heute.erledigt, contains(shake1.id));
      expect(z.huepferVonAussen, 1);
      // Zweimal tippen zählt nur einmal.
      z.ausBenachrichtigungAbhaken(z.heuteDatum, shake1.id);
      expect(z.huepferVonAussen, 1);
    });

    test('Erinnerung von gestern hakt gestern ab', () {
      final z = neuerZustand();
      final gestern = '2026-11-01';
      final id = z.daten.vorlage.last.id;
      z.ausBenachrichtigungAbhaken(gestern, id);
      expect(z.daten.tage[gestern]!.erledigt, contains(id));
      expect(z.heute.erledigt, isEmpty);
      expect(z.huepferVonAussen, 0);
    });

    test('jede Änderung plant neu', () {
      final b = TestBenachrichtigungen();
      final z = neuerZustand(b: b);
      final vorher = b.geplant;
      z.abhaken(z.heute.plan.first.id, erledigt: true);
      expect(b.geplant, vorher + 1);
    });
  });

  group('Gespeichert', () {
    test('alte Dateien ohne Erinnerungs-Angaben bekommen Standardwerte', () {
      final json = testDaten(angelegtAm: morgens).toJson();
      final e = json['einstellungen'] as Map<String, dynamic>
        ..remove('erinnerungenAn')
        ..remove('ruheVon')
        ..remove('ruheBis');
      expect(e, isNot(contains('ruheVon')));
      final vorlage = (json['vorlage'] as List).cast<Map<String, dynamic>>();
      vorlage.add(
        PlanEintrag(
          art: EintragArt.eigener,
          name: 'Tee',
          minuten: 600,
        ).toJson(),
      );
      for (final zeile in vorlage) {
        zeile.remove('erinnern');
      }
      final daten = AppDaten.fromJson(json);
      expect(daten.einstellungen.erinnerungenAn, isTrue);
      expect(daten.einstellungen.ruheVon, 23 * 60);
      expect(daten.einstellungen.ruheBis, 7 * 60);
      expect(daten.vorlage.first.erinnern, isTrue);
      expect(daten.vorlage.last.erinnern, isFalse);
    });
  });

  group('Ansichten', () {
    testWidgets('Schalter in der Zeile bearbeiten', (tester) async {
      handyGross(tester);
      final z = neuerZustand();
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      await tester.tap(find.text('Binder 1'));
      await tester.pumpAndSettle();
      expect(find.text('Bakti erinnert dich zur Uhrzeit.'), findsOneWidget);
      await tester.tap(find.text('Erinnerung'));
      await tester.pumpAndSettle();
      expect(find.text('Keine Erinnerung für diese Zeile.'), findsOneWidget);
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      final binder = z.heute.plan.firstWhere((e) => e.name == 'Binder 1');
      expect(binder.erinnern, isFalse);
      expect(find.byTooltip('Keine Erinnerung'), findsOneWidget);
    });

    testWidgets('Einstellungen: Hauptschalter und Hinweis zur Erlaubnis', (
      tester,
    ) async {
      handyGross(tester);
      final b = TestBenachrichtigungen();
      final z = neuerZustand(b: b);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      await tester.tap(find.text('Einstellungen'));
      await tester.pumpAndSettle();

      expect(find.text('Ruhezeit'), findsOneWidget);
      expect(find.text('23:00'), findsOneWidget);
      expect(find.text('07:00'), findsOneWidget);
      expect(find.text('Benachrichtigungen erlauben'), findsOneWidget);

      b.erlaubtWert = true;
      await tester.tap(find.text('Benachrichtigungen erlauben'));
      await tester.pumpAndSettle();
      expect(b.gefragt, 1);
      expect(find.text('Benachrichtigungen erlauben'), findsNothing);

      await tester.tap(find.text('Erinnerungen'));
      await tester.pumpAndSettle();
      expect(z.daten.einstellungen.erinnerungenAn, isFalse);
      expect(find.text('Ruhezeit'), findsNothing);
    });

    testWidgets('Einrichtungsassistent fragt einmal um Erlaubnis', (
      tester,
    ) async {
      handyGross(tester);
      final b = TestBenachrichtigungen();
      final z = AppZustand(
        testDaten(angelegtAm: morgens),
        benachrichtigungen: b,
        uhr: () => morgens,
      );
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      for (final knopf in ['Los geht’s', 'Weiter', 'Weiter']) {
        await tester.tap(find.text(knopf));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Später in den Einstellungen'));
      await tester.pumpAndSettle();
      expect(find.text('Soll ich dich erinnern?'), findsOneWidget);
      // Abgelehnt: Es geht trotzdem ganz normal weiter.
      await tester.tap(find.text('Ja, gern'));
      await tester.pumpAndSettle();
      expect(b.gefragt, 1);
      expect(find.text('Alles bereit!'), findsOneWidget);
    });
  });
}
