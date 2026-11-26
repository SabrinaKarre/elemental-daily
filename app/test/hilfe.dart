// Gemeinsame Hilfen für die Tests.
//
// Die meisten Tests prüfen Rechenregeln und Ansichten mit einem festen
// Beispielplan. Damit sie nicht von den Voreinstellungen der App abhängen
// (die sich ändern können, z. B. Tagesziel oder Grundvorlage), benutzen sie
// diesen Testplan: Elektrolyte 7:30, Shakes 7:45 / 12:45 / 17:45, Binder
// 11:15 / 16:15, Elektrolyte 22:00, Tagesziel 1400 kcal, Ruhezeit 23–7 Uhr.

import 'package:elemental_daily/daten/modell.dart';

List<PlanEintrag> testVorlage() => [
  PlanEintrag(
    art: EintragArt.elektrolyte,
    name: 'Elektrolyte',
    minuten: 7 * 60 + 30,
  ),
  PlanEintrag(
    art: EintragArt.shake,
    name: 'Shake 1',
    hinweis: 'Langsam trinken',
    minuten: 7 * 60 + 45,
  ),
  PlanEintrag(
    art: EintragArt.binder,
    name: 'Binder 1',
    hinweis: 'Abstände prüfen',
    minuten: 11 * 60 + 15,
  ),
  PlanEintrag(
    art: EintragArt.shake,
    name: 'Shake 2',
    hinweis: 'Langsam trinken',
    minuten: 12 * 60 + 45,
  ),
  PlanEintrag(
    art: EintragArt.binder,
    name: 'Binder 2',
    hinweis: 'Abstände prüfen',
    minuten: 16 * 60 + 15,
  ),
  PlanEintrag(
    art: EintragArt.shake,
    name: 'Shake 3',
    hinweis: 'Langsam trinken',
    minuten: 17 * 60 + 45,
  ),
  PlanEintrag(
    art: EintragArt.elektrolyte,
    name: 'Elektrolyte',
    minuten: 22 * 60,
  ),
];

Einstellungen testEinstellungen() =>
    Einstellungen(tagesziel: 1400, ruhezeitAn: true);

/// Wie [AppDaten], aber mit Testplan und Test-Einstellungen.
AppDaten testDaten({
  required DateTime angelegtAm,
  bool einrichtungFertig = false,
  Einstellungen? einstellungen,
  List<PlanEintrag>? vorlage,
  List<Durchgang>? durchgaenge,
  Map<String, TagEintrag>? tage,
}) => AppDaten(
  angelegtAm: angelegtAm,
  einrichtungFertig: einrichtungFertig,
  einstellungen: einstellungen ?? testEinstellungen(),
  vorlage: vorlage ?? testVorlage(),
  durchgaenge: durchgaenge,
  tage: tage,
);
