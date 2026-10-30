// Hält die App-Daten, ändert sie und speichert nach jeder Änderung.
// Die Ansichten hören auf diesen Zustand und zeichnen sich bei
// Änderungen neu.

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'daten/modell.dart';
import 'daten/speicher.dart';

class AppZustand extends ChangeNotifier {
  /// [speicher] darf in Tests fehlen, dann wird nichts auf die Festplatte
  /// geschrieben. [uhr] lässt sich in Tests auf eine feste Zeit stellen.
  AppZustand(this.daten, {this.speicher, DateTime Function()? uhr})
    : _uhr = uhr ?? DateTime.now {
    // Bis der Einrichtungsassistent gebaut ist: Ohne Durchgang beginnt
    // heute Tag 1.
    if (daten.durchgaenge.isEmpty) {
      daten.durchgaenge.add(Durchgang(start: heuteDatum));
      _speichern();
    }
  }

  final AppDaten daten;
  final Speicher? speicher;
  final DateTime Function() _uhr;
  Future<void> _letzteSpeicherung = Future.value();

  DateTime get jetzt => _uhr();
  String get heuteDatum => datumText(jetzt);
  Durchgang get durchgang => daten.aktuellerDurchgang!;
  int get heuteTagNummer => durchgang.tagNummer(heuteDatum);

  /// Der Tag zu einem Datum. Gibt es ihn noch nicht, entsteht eine frische
  /// Kopie der Vorlage. Gespeichert wird sie erst bei der ersten Änderung,
  /// damit Vorlagen-Änderungen bis dahin noch durchschlagen.
  TagEintrag tag(String datum) =>
      daten.tage[datum] ??
      TagEintrag(
        datum: datum,
        durchgangId: durchgang.id,
        plan: daten.vorlage.map((e) => e.kopie()).toList(),
      );

  TagEintrag get heute => tag(heuteDatum);

  /// Plan eines Tages, nach Uhrzeit sortiert. Einträge mit gleicher
  /// Uhrzeit behalten ihre Reihenfolge.
  List<PlanEintrag> sortierterPlan(TagEintrag tag) => _sortiert(tag.plan);

  static List<PlanEintrag> _sortiert(List<PlanEintrag> plan) {
    final mitStelle = plan.indexed.toList()
      ..sort((a, b) {
        final zeit = a.$2.minuten.compareTo(b.$2.minuten);
        return zeit != 0 ? zeit : a.$1.compareTo(b.$1);
      });
    return [for (final (_, e) in mitStelle) e];
  }

  /// Heute, und ab jetzt gespeichert, weil gleich etwas geändert wird.
  TagEintrag _heuteZumAendern() =>
      daten.tage.putIfAbsent(heuteDatum, () => heute);

  /// Hakt einen Eintrag von heute ab oder nimmt das Häkchen zurück.
  void abhaken(String eintragId, {required bool erledigt}) {
    final tag = _heuteZumAendern();
    if (erledigt) {
      tag.erledigt.add(eintragId);
    } else {
      tag.erledigt.remove(eintragId);
    }
    _fertigUndSpeichern(tag);
  }

  /// Fügt einen neuen Eintrag in den heutigen Plan ein oder ersetzt einen
  /// vorhandenen mit gleicher Kennung. Hat sich die Uhrzeit geändert,
  /// rutschen alle nachfolgenden Einträge um denselben Abstand mit.
  void eintragSpeichern(PlanEintrag eintrag) {
    final tag = _heuteZumAendern();
    final stelle = tag.plan.indexWhere((e) => e.id == eintrag.id);
    if (stelle < 0) {
      tag.plan.add(eintrag);
    } else {
      final neueZeit = eintrag.minuten;
      eintrag.minuten = tag.plan[stelle].minuten;
      tag.plan[stelle] = eintrag;
      _verschieben(tag, eintrag, neueZeit);
    }
    _fertigUndSpeichern(tag);
  }

  /// Ändert die Uhrzeit eines Eintrags von heute. Alle nachfolgenden
  /// Einträge verschieben sich um denselben Abstand.
  void uhrzeitAendern(String eintragId, int neueMinuten) {
    final tag = _heuteZumAendern();
    _verschieben(
      tag,
      tag.plan.firstWhere((e) => e.id == eintragId),
      neueMinuten,
    );
    _fertigUndSpeichern(tag);
  }

  void _verschieben(TagEintrag tag, PlanEintrag eintrag, int neueMinuten) {
    final abstand = neueMinuten - eintrag.minuten;
    if (abstand == 0) return;
    final sortiert = _sortiert(tag.plan);
    for (final e in sortiert.skip(sortiert.indexOf(eintrag) + 1)) {
      e.minuten = (e.minuten + abstand).clamp(0, 24 * 60 - 1);
    }
    eintrag.minuten = neueMinuten;
  }

  /// Löscht einen Eintrag aus dem heutigen Plan. Gibt ihn zurück, damit
  /// er mit [eintragSpeichern] wiederhergestellt werden kann.
  PlanEintrag eintragLoeschen(String eintragId) {
    final tag = _heuteZumAendern();
    final eintrag = tag.plan.firstWhere((e) => e.id == eintragId);
    tag.plan.remove(eintrag);
    _fertigUndSpeichern(tag);
    return eintrag;
  }

  /// „Wie geht es dir?“ für heute ändern, z. B.
  /// `befindenAendern((b) => b.energie = 2)`.
  void befindenAendern(void Function(Befinden) aenderung) {
    aenderung(_heuteZumAendern().befinden);
    _speichern();
  }

  List<Zutat> get zutaten => daten.einstellungen.zutaten;

  void zutatenSpeichern(List<Zutat> zutaten) {
    daten.einstellungen.zutaten = zutaten;
    _speichern();
  }

  /// Trägt die tatsächlich abgemessene Menge einer Zutat für einen Shake
  /// von heute ein. Die übrigen Zutaten behalten ihre geplante Menge.
  void istMengeSetzen(String shakeId, String zutatId, double gramm) {
    final tag = _heuteZumAendern();
    final shake = tag.plan.firstWhere((e) => e.id == shakeId);
    tag.istMengen.putIfAbsent(shakeId, () => Map.of(shake.mengen))[zutatId] =
        gramm;
    _speichern();
  }

  /// Zurück zu den geplanten Mengen.
  void istMengenZuruecksetzen(String shakeId) {
    _heuteZumAendern().istMengen.remove(shakeId);
    _speichern();
  }

  /// Kalorien aller Shakes von heute, mit Ist-Mengen, wo es welche gibt.
  double get kalorienHeute {
    final tag = heute;
    return tag.plan
        .where((e) => e.art == EintragArt.shake)
        .fold(0.0, (summe, s) => summe + kalorien(tag.mengenFuer(s), zutaten));
  }

  /// Ob der heutige Plan anders ist als die Vorlage.
  bool get heuteWeichtVonVorlageAb =>
      jsonEncode(sortierterPlan(heute)) != jsonEncode(_sortiert(daten.vorlage));

  /// Übernimmt den heutigen Plan als Vorlage für alle kommenden Tage.
  void alsVorlageSpeichern() {
    daten.vorlage = sortierterPlan(heute).map((e) => e.kopie()).toList();
    _speichern();
  }

  /// Sind alle Einträge erledigt, gilt der Tag als abgeschlossen.
  /// Häkchen gelöschter Einträge bleiben stehen, damit „Rückgängig“ sie
  /// zurückbringt. Gezählt wird ohnehin nur, was im Plan steht.
  void _fertigUndSpeichern(TagEintrag tag) {
    tag.abgeschlossen =
        tag.plan.isNotEmpty &&
        tag.plan.every((e) => tag.erledigt.contains(e.id));
    _speichern();
  }

  void _speichern() {
    notifyListeners();
    final ziel = speicher;
    if (ziel == null) return;
    // Nacheinander speichern, nie zwei Mal gleichzeitig.
    _letzteSpeicherung = _letzteSpeicherung.then((_) => ziel.speichern(daten));
  }

  /// Wartet, bis alles auf der Festplatte ist (für Tests).
  Future<void> fertigGespeichert() => _letzteSpeicherung;
}
