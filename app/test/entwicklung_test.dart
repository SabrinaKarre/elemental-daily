import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hilfe.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/entwicklung/auswertung.dart';
import 'package:elemental_daily/main.dart';
import 'package:elemental_daily/zustand.dart';

void handyGross(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

/// Durchgang ab 1.11.2026, heute ist der 14.11.2026.
/// [energien] gilt für die Tage ab dem 1.11., null heißt kein Eintrag.
AppZustand mitBefinden(List<int?> energien, {List<int?> baeuche = const []}) {
  var zeit = DateTime(2026, 11, 1, 20);
  final z = AppZustand(
    testDaten(angelegtAm: zeit, einrichtungFertig: true),
    uhr: () => zeit,
  );
  for (var i = 0; i < 14; i++) {
    final e = i < energien.length ? energien[i] : null;
    final b = i < baeuche.length ? baeuche[i] : null;
    if (e != null || b != null) {
      z.befindenAendern(
        (x) => x
          ..energie = e
          ..bauch = b,
      );
    }
    if (i < 13) zeit = zeit.add(const Duration(days: 1));
  }
  return z;
}

void main() {
  group('Auswertung', () {
    test('Zeiträume enden heute', () {
      final woche = zeitraumTage(Zeitraum.woche, '2026-11-14', '2026-11-01');
      expect(woche.first, '2026-11-08');
      expect(woche.last, '2026-11-14');
      expect(
        zeitraumTage(Zeitraum.monat, '2026-11-14', '2026-11-01').length,
        30,
      );
      expect(
        zeitraumTage(Zeitraum.alles, '2026-11-14', '2026-11-01').length,
        14,
      );
    });

    test('Reihe hat Lücken, Durchschnitt nur über Einträge', () {
      final z = mitBefinden([1, null, 3]);
      final tage = zeitraumTage(
        Zeitraum.alles,
        z.heuteDatum,
        z.durchgang.start,
      );
      final werte = reihe(z.daten, tage, energie);
      expect(werte.take(3), [1, null, 3]);
      expect(schnitt(werte), 2);
      expect(energie.stufeFuer(2), 'Mittel');
    });

    test('Vergleich mit der Woche davor', () {
      // Erste Woche Energie 1, zweite Woche Energie 3
      final z = mitBefinden([...List.filled(7, 1), ...List.filled(7, 3)]);
      expect(
        vergleich(z.daten, Zeitraum.woche, z.heuteDatum, energie),
        '↑ mehr als letzte Woche',
      );
      final gleich = mitBefinden(List.filled(14, 2));
      expect(
        vergleich(gleich.daten, Zeitraum.woche, gleich.heuteDatum, energie),
        'ähnlich wie letzte Woche',
      );
      // Ohne Einträge in der Woche davor kein Vergleich
      final kurz = mitBefinden([...List.filled(7, null), 2, 2]);
      expect(
        vergleich(kurz.daten, Zeitraum.woche, kurz.heuteDatum, energie),
        isNull,
      );
    });

    test('Bakti beschreibt nur, was eingetragen ist', () {
      final leer = mitBefinden([]);
      final tage = zeitraumTage(
        Zeitraum.alles,
        leer.heuteDatum,
        leer.durchgang.start,
      );
      expect(baktiHinweis(leer.daten, tage), contains('Trag bei'));

      final ruhig = mitBefinden([2, 2, 2], baeuche: [1, 0, 0, 0]);
      expect(baktiHinweis(ruhig.daten, tage), contains('ruhig'));

      final einige = mitBefinden([2, null, 3]);
      expect(baktiHinweis(einige.daten, tage), contains('an 2 Tagen'));
    });
  });

  group('Entwicklung-Seite', () {
    testWidgets('zeigt Kurven und schaltet den Zeitraum um', (tester) async {
      handyGross(tester);
      final z = mitBefinden([...List.filled(7, 1), ...List.filled(7, 3)]);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      await tester.tap(find.text('Entwicklung'));
      await tester.pumpAndSettle();

      expect(find.text('↑ mehr als letzte Woche'), findsOneWidget);
      expect(find.text('Bauch'), findsOneWidget);
      expect(find.text('Hunger'), findsOneWidget);
      expect(find.text('Schlaf'), findsOneWidget);
      // Wochentage unter der Kurve: 8.11.2026 war ein Sonntag
      expect(find.text('So'), findsOneWidget);

      await tester.tap(find.text('Alles'));
      await tester.pumpAndSettle();
      expect(find.text('↑ mehr als letzte Woche'), findsNothing);
      expect(find.text('1.11.'), findsOneWidget);
    });

    testWidgets('ohne Einträge freundlicher Hinweis statt leerer Kurve', (
      tester,
    ) async {
      handyGross(tester);
      final z = mitBefinden([]);
      await tester.pumpWidget(ElementalDailyApp(zustand: z));
      await tester.tap(find.text('Entwicklung'));
      await tester.pumpAndSettle();
      expect(find.text('Noch keine Einträge'), findsOneWidget);
      expect(find.textContaining('Trag bei'), findsOneWidget);
    });
  });
}
