// Speichert alle App-Daten in einer Datei im geschützten Ordner der App.
// Android sichert diesen Ordner automatisch über das Google-Konto.

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'modell.dart';

class Speicher {
  Speicher(this.ordner);

  /// Der Ordner, in dem die Dateien liegen. Auf dem Handy der geschützte
  /// App-Ordner, in Tests ein Ordner auf dem Laptop.
  final Directory ordner;

  /// Öffnet den Speicher im geschützten Ordner der App.
  static Future<Speicher> oeffnen() async =>
      Speicher(await getApplicationSupportDirectory());

  File get _datei => File('${ordner.path}/elemental-daily.json');

  /// Die vorige Version, falls die Hauptdatei einmal unlesbar sein sollte.
  File get _reserve => File('${ordner.path}/elemental-daily.reserve.json');
  File get _neu => File('${ordner.path}/elemental-daily.neu.json');

  /// Lädt die Daten. Ist die Datei kaputt, wird die Reserve genommen.
  /// Gibt es noch gar nichts, entstehen frische Daten mit der Grundvorlage.
  Future<AppDaten> laden() async {
    for (final datei in [_datei, _reserve]) {
      if (!await datei.exists()) continue;
      try {
        final json = jsonDecode(await datei.readAsString());
        return AppDaten.fromJson(json as Map<String, dynamic>);
      } catch (_) {
        // Unlesbar: weiter mit der nächsten Datei.
      }
    }
    return AppDaten(angelegtAm: DateTime.now());
  }

  /// Speichert sicher: Erst wird eine neue Datei vollständig geschrieben,
  /// die bisherige wird zur Reserve, dann ersetzt die neue sie in einem
  /// Rutsch. Bricht unterwegs etwas ab, bleibt immer eine lesbare Datei übrig.
  Future<void> speichern(AppDaten daten) async {
    await ordner.create(recursive: true);
    final text = const JsonEncoder.withIndent(' ').convert(daten.toJson());
    await _neu.writeAsString(text, flush: true);
    if (await _datei.exists()) {
      await _datei.copy(_reserve.path);
    }
    await _neu.rename(_datei.path);
  }
}
