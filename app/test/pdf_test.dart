import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/entwicklung/pdf_uebersicht.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

/// Beispiel: Durchgang ab 1.11.2026, fünf Tage mit Einträgen.
AppZustand beispiel() {
  var zeit = DateTime(2026, 11, 1, 20);
  final kollagen = Zutat(name: 'Kollagen', kcalPro100g: 360);
  final z = AppZustand(
    testDaten(
      angelegtAm: zeit,
      einrichtungFertig: true,
      einstellungen: Einstellungen(tagesziel: 1400, zutaten: [kollagen]),
    ),
    uhr: () => zeit,
  );
  z.rezeptSpeichern([kollagen], {kollagen.id: 100});
  for (var i = 0; i < 5; i++) {
    final plan = z.sortierterPlan(z.heute);
    for (final e in plan.take(i == 4 ? 3 : plan.length)) {
      z.abhaken(e.id, erledigt: true);
    }
    z.befindenAendern(
      (b) => b
        ..energie = 1 + i % 3
        ..bauch = i < 2 ? 1 : 0
        ..hunger = 1
        ..schlaf = 2
        ..stuhlgang = 'normal'
        ..notizen = i == 2 ? 'Spaziergang „am See“' : '',
    );
    zeit = zeit.add(const Duration(days: 1));
  }
  return z;
}

void main() {
  test('Kalorien zählen nur abgehakte Shakes', () {
    final z = beispiel();
    // Tag 5: nur die ersten 3 Punkte abgehakt, darunter Shake 1
    final tag5 = z.daten.tage['2026-11-05']!;
    expect(kalorienAbgehakt(tag5, z.zutaten), closeTo(1400 / 3, 3));
    final tag1 = z.daten.tage['2026-11-01']!;
    expect(kalorienAbgehakt(tag1, z.zutaten), closeTo(1400, 5));
  });

  test('PDF entsteht, mit und ohne Notizen', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final z = beispiel();
    Future<List<int>> pdf(bool notizen) => uebersichtPdf(
      daten: z.daten,
      durchgang: z.durchgang,
      heute: z.heuteDatum,
      mitNotizen: notizen,
    );
    final mit = await pdf(true);
    final ohne = await pdf(false);
    expect(String.fromCharCodes(mit.take(4)), '%PDF');
    expect(mit.length, greaterThan(ohne.length));

    // Zum Anschauen ablegen, wenn ein Ordner dafür angegeben ist.
    final ordner = Platform.environment['PDF_AUSGABE'];
    if (ordner != null) {
      await File('$ordner/beispiel-mit-notizen.pdf').writeAsBytes(mit);
    }
  });

  testWidgets('Knopf fragt nach den Notizen', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ElementalDailyApp(zustand: beispiel()));
    await tester.tap(find.text('Entwicklung'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('PDF für meine Betreuung'));
    await tester.pumpAndSettle();
    expect(find.text('Übersicht als PDF'), findsOneWidget);
    expect(find.text('Notizen mitnehmen'), findsOneWidget);
    final schalter = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(schalter.value, isFalse);
  });
}
