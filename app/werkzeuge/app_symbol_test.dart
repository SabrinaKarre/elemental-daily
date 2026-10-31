// Werkzeug, kein normaler Test: zeichnet das App-Symbol mit Bakti und
// legt die Bilder für Android ab. Läuft nur, wenn man es ausdrücklich
// aufruft, z. B.:
//
//   flutter test werkzeuge/app_symbol_test.dart
//
// Umgebungsvariablen:
//   AUSGABE  Ordner für die Vorschau (sonst wird keine Vorschau gespeichert)
//   ANDROID  "ja": die Symbol-Dateien in android/app/src/main/res schreiben

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:elemental_daily/design.dart';
import 'package:elemental_daily/heute/bakti.dart';
import 'package:elemental_daily/heute/bakti_spruch.dart';

/// Die Entwürfe: Hintergrundfarbe des Symbols.
const entwuerfe = {'mint': mintHell, 'koralle': koralle, 'gelb': gelb};

/// Das Symbol: Bakti mittig auf farbigem Grund. [anteil] ist Baktis Breite
/// im Verhältnis zur Kantenlänge.
Widget symbol(double groesse, Color grund, {double anteil = 0.62}) =>
    Container(
      width: groesse,
      height: groesse,
      color: grund,
      alignment: Alignment.center,
      // Bakti ist etwas breiter als hoch; leicht nach unten, damit die
      // Geißeln oben Platz haben.
      child: Padding(
        padding: EdgeInsets.only(top: groesse * 0.04),
        child: Bakti(stimmung: BaktiStimmung.froehlich, breite: groesse * anteil),
      ),
    );

Future<List<int>> alsPng(WidgetTester tester, Widget kind, Size groesse) async {
  final schluessel = GlobalKey();
  tester.view.physicalSize = groesse;
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(key: schluessel, child: kind),
      ),
    ),
  );
  final bild = await tester.runAsync(() async {
    final grenze =
        schluessel.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await grenze.toImage();
    final daten = await image.toByteData(format: ui.ImageByteFormat.png);
    return daten!.buffer.asUint8List();
  });
  return bild!;
}

/// Dateien schreiben geht in Widget-Tests nur außerhalb der gespielten Zeit.
Future<void> speichern(String pfad, List<int> png, WidgetTester tester) =>
    tester.runAsync(() async {
      final datei = File(pfad);
      await datei.parent.create(recursive: true);
      await datei.writeAsBytes(png);
    });

void main() {
  testWidgets('Vorschau der Entwürfe', (tester) async {
    final ordner = Platform.environment['AUSGABE'];
    if (ordner == null) return;
    addTearDown(tester.view.reset);
    const kante = 420.0;
    // Nebeneinander, rund zugeschnitten wie auf dem Startbildschirm.
    final png = await alsPng(
      tester,
      Container(
        color: Colors.white,
        padding: const EdgeInsets.all(30),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, farbe) in entwuerfe.values.indexed) ...[
              if (i > 0) const SizedBox(width: 30),
              ClipOval(child: symbol(kante, farbe)),
            ],
          ],
        ),
      ),
      const Size(3 * kante + 4 * 30, kante + 60),
    );
    await speichern('$ordner/symbol-entwuerfe.png', png, tester);
  });

  testWidgets('Symbol-Dateien für Android', (tester) async {
    final entwurf = Platform.environment['ENTWURF'];
    if (Platform.environment['ANDROID'] != 'ja' || entwurf == null) return;
    addTearDown(tester.view.reset);
    final grund = entwuerfe[entwurf]!;
    const res = 'android/app/src/main/res';
    const dichten = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0,
    };
    for (final MapEntry(key: name, value: faktor) in dichten.entries) {
      // Klassisches Symbol (48 dp) für ältere Android-Versionen.
      final klassisch = 48 * faktor;
      await speichern(
        '$res/mipmap-$name/ic_launcher.png',
        await alsPng(tester, symbol(klassisch, grund), Size.square(klassisch)),
        tester,
      );
      // Vordergrund für das anpassbare Symbol (108 dp, davon bleiben
      // innen 66 dp sicher sichtbar). Hintergrund kommt als Farbe dazu.
      final vorne = 108 * faktor;
      await speichern(
        '$res/drawable-$name/ic_launcher_foreground.png',
        await alsPng(
          tester,
          symbol(vorne, Colors.transparent, anteil: 0.40),
          Size.square(vorne),
        ),
        tester,
      );
    }
  });
}
