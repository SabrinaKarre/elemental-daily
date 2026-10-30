import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/daten/speicher.dart';

/// Beispieldaten mit allem, was es gibt.
AppDaten beispiel() {
  final kollagen = Zutat(name: 'Kollagen', kcalPro100g: 360);
  final malto = Zutat(name: 'Maltodextrin', kcalPro100g: 380);
  final shake = PlanEintrag(
    art: EintragArt.shake,
    name: 'Shake 1',
    minuten: 7 * 60 + 45,
    mengen: {kollagen.id: 60, malto.id: 45},
  );
  final durchgang = Durchgang(start: '2026-11-02');
  return AppDaten(
    angelegtAm: DateTime(2026, 10, 30, 21, 15),
    einrichtungFertig: true,
    einstellungen: Einstellungen(tagesziel: 1500, zutaten: [kollagen, malto]),
    vorlage: [shake],
    durchgaenge: [durchgang],
    tage: {
      '2026-11-02': TagEintrag(
        datum: '2026-11-02',
        durchgangId: durchgang.id,
        plan: [shake.kopie()],
        erledigt: {shake.id},
        istMengen: {
          shake.id: {kollagen.id: 55.5, malto.id: 45},
        },
        abgeschlossen: true,
        befinden: Befinden(energie: 2, stuhlgang: 'normal', notizen: 'Gut'),
      ),
    },
  );
}

void main() {
  group('Datenmodell', () {
    test('übersteht den Weg in JSON und zurück ohne Verluste', () {
      final original = beispiel();
      final text = jsonEncode(original.toJson());
      final zurueck = AppDaten.fromJson(
        jsonDecode(text) as Map<String, dynamic>,
      );

      expect(jsonEncode(zurueck.toJson()), text);
      expect(zurueck.tage['2026-11-02']!.befinden.energie, 2);
      expect(zurueck.einstellungen.zutaten.first.kcalPro100g, 360);
    });

    test('rechnet Kalorien aus Gramm und kcal pro 100 g', () {
      final daten = beispiel();
      final shake = daten.vorlage.first;
      // 60 g × 3,6 + 45 g × 3,8 = 216 + 171
      expect(
        kalorien(shake.mengen, daten.einstellungen.zutaten),
        closeTo(387, 0.001),
      );
    });

    test('nimmt Ist-Mengen, wenn es welche gibt, sonst die geplanten', () {
      final daten = beispiel();
      final tag = daten.tage['2026-11-02']!;
      final zutaten = daten.einstellungen.zutaten;
      // 55,5 g × 3,6 + 45 g × 3,8 = 199,8 + 171
      expect(
        kalorien(tag.mengenFuer(tag.plan.first), zutaten),
        closeTo(370.8, 0.001),
      );

      tag.istMengen.clear();
      expect(
        kalorien(tag.mengenFuer(tag.plan.first), zutaten),
        closeTo(387, 0.001),
      );
    });

    test('zählt Diät-Tage ab dem Start, auch über die Zeitumstellung', () {
      final durchgang = Durchgang(start: '2026-10-20');
      expect(durchgang.tagNummer('2026-10-20'), 1);
      // Am 25.10.2026 wird die Uhr zurückgestellt.
      expect(durchgang.tagNummer('2026-10-26'), 7);
      expect(durchgang.tagNummer('2026-11-03'), 15);
    });

    test('zeigt Uhrzeiten mit führender Null', () {
      expect(
        PlanEintrag(
          art: EintragArt.eigener,
          name: 'x',
          minuten: 7 * 60 + 5,
        ).uhrzeit,
        '07:05',
      );
    });

    test('lehnt fremde Dateien ab', () {
      expect(
        () => AppDaten.fromJson({'format': 'etwas anderes', 'version': 1}),
        throwsFormatException,
      );
    });
  });

  group('Speicher', () {
    late Directory ordner;
    late Speicher speicher;

    setUp(() async {
      ordner = await Directory.systemTemp.createTemp('elemental_test');
      speicher = Speicher(ordner);
    });

    tearDown(() => ordner.delete(recursive: true));

    test('beginnt ohne Datei mit der Grundvorlage', () async {
      final daten = await speicher.laden();
      expect(daten.vorlage, isNotEmpty);
      expect(daten.einrichtungFertig, isFalse);
    });

    test('lädt genau das, was gespeichert wurde', () async {
      final original = beispiel();
      await speicher.speichern(original);
      final geladen = await speicher.laden();
      expect(jsonEncode(geladen.toJson()), jsonEncode(original.toJson()));
      expect(geladen.einstellungen.tagesziel, 1500);
      expect(geladen.tage['2026-11-02']!.abgeschlossen, isTrue);
    });

    test('nimmt die Reserve, wenn die Hauptdatei kaputt ist', () async {
      final erste = beispiel()..einstellungen.tagesziel = 1200;
      await speicher.speichern(erste);
      final zweite = beispiel()..einstellungen.tagesziel = 1300;
      await speicher.speichern(zweite);

      await File('${ordner.path}/elemental-daily.json')
          .writeAsString('{ kaputt');

      final geladen = await speicher.laden();
      expect(geladen.einstellungen.tagesziel, 1200);
    });

    test('hinterlässt keine halbfertige Zwischendatei', () async {
      await speicher.speichern(beispiel());
      await speicher.speichern(beispiel());
      expect(
        await File('${ordner.path}/elemental-daily.neu.json').exists(),
        isFalse,
      );
    });
  });
}
