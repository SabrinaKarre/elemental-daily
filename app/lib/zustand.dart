// Hält die App-Daten, ändert sie und speichert nach jeder Änderung.
// Die Ansichten hören auf diesen Zustand und zeichnen sich bei
// Änderungen neu.

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'daten/modell.dart';
import 'daten/planung.dart';
import 'daten/speicher.dart';
import 'erinnerungen/benachrichtigungen.dart';

class AppZustand extends ChangeNotifier {
  /// [speicher] darf in Tests fehlen, dann wird nichts auf die Festplatte
  /// geschrieben. [uhr] lässt sich in Tests auf eine feste Zeit stellen.
  AppZustand(
    this.daten, {
    this.speicher,
    this.benachrichtigungen,
    DateTime Function()? uhr,
  }) : _uhr = uhr ?? DateTime.now {
    // Vorläufig heute Tag 1. Der Einrichtungsassistent legt den
    // richtigen Starttag fest.
    if (daten.durchgaenge.isEmpty) {
      daten.durchgaenge.add(Durchgang(start: heuteDatum));
      _speichern();
    }
  }

  final AppDaten daten;
  final Speicher? speicher;

  /// Erlaubnis und Planung der Erinnerungen auf dem Handy. Fehlt in Tests.
  final Benachrichtigungen? benachrichtigungen;
  final DateTime Function() _uhr;

  /// Zählt Häkchen, die direkt in einer Benachrichtigung gesetzt wurden.
  /// Die Heute-Ansicht lässt Bakti dafür hüpfen, sobald man hinschaut.
  int huepferVonAussen = 0;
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
  TagEintrag _heuteZumAendern() => _tagZumAendern(heuteDatum);

  TagEintrag _tagZumAendern(String datum) =>
      daten.tage.putIfAbsent(datum, () => tag(datum));

  /// Hakt einen Eintrag ab oder nimmt das Häkchen zurück. Ohne [datum]
  /// geht es um heute.
  void abhaken(String eintragId, {required bool erledigt, String? datum}) {
    final tag = _tagZumAendern(datum ?? heuteDatum);
    if (erledigt) {
      tag.erledigt.add(eintragId);
    } else {
      tag.erledigt.remove(eintragId);
    }
    _fertigUndSpeichern(tag);
  }

  /// „Erledigt“ in einer Benachrichtigung: abhaken wie in der App, und
  /// Bakti hüpft, sobald die Heute-Ansicht zu sehen ist.
  void ausBenachrichtigungAbhaken(String datum, String eintragId) {
    final tag = daten.tage[datum];
    if (tag != null && tag.erledigt.contains(eintragId)) return;
    if (datum == heuteDatum) huepferVonAussen++;
    abhaken(eintragId, erledigt: true, datum: datum);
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

  /// Ab dem ersten Wartetag nach dem Test kann die Diät abgeschlossen werden.
  bool get kannAbschliessen =>
      !durchgang.abgeschlossen && heuteTagNummer > daten.einstellungen.testtag;

  /// Schließt die Diät ab, heute ist der letzte Tag. [notiz] ist das
  /// Testergebnis in eigenen Worten, freiwillig.
  void diaetAbschliessen(String notiz) {
    durchgang
      ..abgeschlossenAm = heuteDatum
      ..ergebnisNotiz = notiz.trim();
    _speichern();
  }

  /// Letzter Tag des Durchgangs: der Abschlusstag, solange er läuft heute.
  String get abschlussOderHeute => durchgang.abgeschlossenAm ?? heuteDatum;

  /// Wie viele Tage im laufenden Durchgang abgeschlossen sind.
  int get abgeschlosseneTage => daten.tage.values
      .where((t) => t.durchgangId == durchgang.id && t.abgeschlossen)
      .length;

  /// Merkt sich, dass die Funken für diesen Tag gezeigt wurden.
  void funkenAbgespielt(String datum) {
    final tag = daten.tage[datum];
    if (tag == null || tag.funkenGezeigt) return;
    tag.funkenGezeigt = true;
    _speichern();
  }

  /// „Wie geht es dir?“ ändern, z. B. `befindenAendern((b) => b.energie = 2)`.
  /// Ohne [datum] für heute.
  void befindenAendern(void Function(Befinden) aenderung, {String? datum}) {
    aenderung(_tagZumAendern(datum ?? heuteDatum).befinden);
    _speichern();
  }

  /// Der wievielte Diät-Tag ein Datum ist, im Durchgang, zu dem der Tag
  /// gehört (bei älteren Durchgängen also deren Zählung).
  int tagNummerAm(String datum) {
    final id = daten.tage[datum]?.durchgangId;
    final d =
        daten.durchgaenge.where((d) => d.id == id).firstOrNull ?? durchgang;
    return d.tagNummer(datum);
  }

  /// Ob sich ein Tag im Kalender öffnen lässt: Tage mit Einträgen immer,
  /// sonst nur Tage im laufenden Durchgang (bis zu seinem Abschluss).
  bool kannTagOeffnen(String datum) {
    if (daten.tage.containsKey(datum)) return true;
    if (datum.compareTo(durchgang.start) < 0) return false;
    final ende = durchgang.abgeschlossenAm;
    return ende == null || datum.compareTo(ende) <= 0;
  }

  List<Zutat> get zutaten => daten.einstellungen.zutaten;

  /// Das Rezept pro Shake laut Vorlage (vom ersten Shake).
  Map<String, double> get rezeptProShake =>
      _sortiert(daten.vorlage)
          .where((e) => e.art == EintragArt.shake)
          .firstOrNull
          ?.mengen ??
      {};

  /// Speichert Zutaten und das Rezept pro Shake. Alle Shakes der Vorlage
  /// bekommen das Rezept, im gleichen Verhältnis ans Tagesziel angepasst.
  void rezeptSpeichern(List<Zutat> zutaten, Map<String, double> rezept) {
    daten.einstellungen.zutaten = zutaten;
    mengenAnsZielAnpassen(
      daten.vorlage,
      zutaten,
      daten.einstellungen.tagesziel,
      rezept: rezept,
    );
    _heuteNachziehen();
    _speichern();
  }

  /// Ändert Einstellungen. Bei neuem Tagesziel oder neuer Shake-Anzahl
  /// werden die Shakes in der Vorlage neu verteilt und die Mengen angepasst.
  void einstellungenAendern({
    int? tagesziel,
    int? shakesProTag,
    int? testtag,
    bool? hungerAbfragen,
    bool? schlafAbfragen,
    bool? erinnerungenAn,
    bool? ruhezeitAn,
    Aminosaeuren? aminosaeuren,
    int? ruheVon,
    int? ruheBis,
  }) {
    final e = daten.einstellungen;
    final planAendern =
        (tagesziel != null && tagesziel != e.tagesziel) ||
        (shakesProTag != null && shakesProTag != e.shakesProTag);
    e
      ..tagesziel = tagesziel ?? e.tagesziel
      ..shakesProTag = shakesProTag ?? e.shakesProTag
      ..testtag = testtag ?? e.testtag
      ..hungerAbfragen = hungerAbfragen ?? e.hungerAbfragen
      ..schlafAbfragen = schlafAbfragen ?? e.schlafAbfragen
      ..erinnerungenAn = erinnerungenAn ?? e.erinnerungenAn
      ..ruhezeitAn = ruhezeitAn ?? e.ruhezeitAn
      ..aminosaeuren = aminosaeuren ?? e.aminosaeuren
      ..ruheVon = ruheVon ?? e.ruheVon
      ..ruheBis = ruheBis ?? e.ruheBis;
    if (planAendern) {
      daten.vorlage = shakesVerteilen(daten.vorlage, e.shakesProTag);
      mengenAnsZielAnpassen(daten.vorlage, e.zutaten, e.tagesziel);
      _heuteNachziehen();
    }
    _speichern();
  }

  /// Ob heute schon etwas abgehakt oder abgemessen wurde. Dann bleibt der
  /// heutige Plan bei Vorlagen-Änderungen, wie er ist.
  bool get heuteBegonnen {
    final tag = daten.tage[heuteDatum];
    return tag != null && (tag.erledigt.isNotEmpty || tag.istMengen.isNotEmpty);
  }

  /// Übernimmt eine geänderte Vorlage auch für heute, solange heute noch
  /// nichts erledigt ist.
  void _heuteNachziehen() {
    final tag = daten.tage[heuteDatum];
    if (tag == null || heuteBegonnen) return;
    tag.plan = daten.vorlage.map((e) => e.kopie()).toList();
  }

  /// Beginnt einen neuen Durchgang mit heute als Tag 1. Die bisherigen
  /// Tage bleiben erhalten.
  void neuenDurchgangStarten() {
    daten.durchgaenge.add(Durchgang(start: heuteDatum));
    // Heute gehört ab jetzt zum neuen Durchgang.
    daten.tage[heuteDatum]?.durchgangId = durchgang.id;
    _speichern();
  }

  /// Schließt den Einrichtungsassistenten ab.
  void einrichtungAbschliessen({
    required int heuteIstTag,
    required int tagesziel,
    required int shakesProTag,
    required int testtag,
    required List<Zutat> zutaten,
    Aminosaeuren aminosaeuren = Aminosaeuren.keine,
    required Map<String, double> rezept,
  }) {
    final start = datumText(jetzt.subtract(Duration(days: heuteIstTag - 1)));
    final neu = Durchgang(start: start);
    // Der vorläufige Durchgang wird ersetzt, schon angelegte Tage
    // wandern mit.
    daten.durchgaenge = [neu];
    for (final tag in daten.tage.values) {
      tag.durchgangId = neu.id;
    }
    daten.einstellungen
      ..tagesziel = tagesziel
      ..shakesProTag = shakesProTag
      ..testtag = testtag
      ..zutaten = zutaten
      ..aminosaeuren = aminosaeuren;
    daten.vorlage = shakesVerteilen(daten.vorlage, shakesProTag);
    mengenAnsZielAnpassen(daten.vorlage, zutaten, tagesziel, rezept: rezept);
    _heuteNachziehen();
    daten.einrichtungFertig = true;
    _speichern();
  }

  /// Trägt die tatsächlich abgemessene Menge einer Zutat für einen Shake
  /// ein (ohne [datum] für heute). Die übrigen Zutaten behalten ihre
  /// geplante Menge.
  void istMengeSetzen(
    String shakeId,
    String zutatId,
    double gramm, {
    String? datum,
  }) {
    final tag = _tagZumAendern(datum ?? heuteDatum);
    final shake = tag.plan.firstWhere((e) => e.id == shakeId);
    tag.istMengen.putIfAbsent(shakeId, () => Map.of(shake.mengen))[zutatId] =
        gramm;
    _speichern();
  }

  /// Zurück zu den geplanten Mengen.
  void istMengenZuruecksetzen(String shakeId, {String? datum}) {
    _tagZumAendern(datum ?? heuteDatum).istMengen.remove(shakeId);
    _speichern();
  }

  /// Kalorien aller Shakes von heute, mit Ist-Mengen, wo es welche gibt.
  double get kalorienHeute => kalorienAm(heuteDatum);

  /// Kalorien aller Shakes eines Tages, mit Ist-Mengen, wo es welche gibt.
  double kalorienAm(String datum) {
    final tag = this.tag(datum);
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
    // Erinnerungen wandern mit jeder Änderung mit.
    benachrichtigungen?.neuPlanen(daten);
    final ziel = speicher;
    if (ziel == null) return;
    // Nacheinander speichern, nie zwei Mal gleichzeitig.
    _letzteSpeicherung = _letzteSpeicherung.then((_) => ziel.speichern(daten));
  }

  /// Wartet, bis alles auf der Festplatte ist (für Tests).
  Future<void> fertigGespeichert() => _letzteSpeicherung;
}
