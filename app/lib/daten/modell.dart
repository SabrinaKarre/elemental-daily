// Das Datenmodell von Elemental Daily: alles, was sich die App merkt.
// Jede Klasse kann sich in JSON verwandeln (toJson) und daraus wieder
// entstehen (fromJson), damit alles in einer Datei gespeichert werden kann.

import 'dart:math';

/// Erzeugt eine zufällige, eindeutige Kennung für Einträge, Zutaten usw.
String neueId() {
  final zufall = Random.secure();
  return List.generate(12, (_) => zufall.nextInt(16).toRadixString(16)).join();
}

/// Datum ohne Uhrzeit als Text, z. B. "2026-10-30".
String datumText(DateTime datum) =>
    '${datum.year.toString().padLeft(4, '0')}-'
    '${datum.month.toString().padLeft(2, '0')}-'
    '${datum.day.toString().padLeft(2, '0')}';

/// Liest ein Datum wie "2026-10-30". Ohne Uhrzeit und Zeitzone, damit die
/// Zeitumstellung beim Tagezählen nichts durcheinanderbringt.
DateTime datumAusText(String text) {
  final teile = text.split('-').map(int.parse).toList();
  return DateTime.utc(teile[0], teile[1], teile[2]);
}

/// Welche Art von Eintrag eine Zeile im Tagesplan ist.
/// Bestimmt Symbol und Farbe in der Tagesansicht.
enum EintragArt { shake, elektrolyte, binder, ergaenzung, eigener }

/// Eine Zutat für die Shakes, so wie sie auf dem Etikett steht.
class Zutat {
  Zutat({String? id, required this.name, required this.kcalPro100g})
    : id = id ?? neueId();

  final String id;
  String name;
  double kcalPro100g;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kcalPro100g': kcalPro100g,
  };

  factory Zutat.fromJson(Map<String, dynamic> json) => Zutat(
    id: json['id'] as String,
    name: json['name'] as String,
    kcalPro100g: (json['kcalPro100g'] as num).toDouble(),
  );
}

/// Eine Zeile im Tagesplan, z. B. „Shake 1 um 07:45“.
class PlanEintrag {
  PlanEintrag({
    String? id,
    required this.art,
    required this.name,
    this.hinweis = '',
    required this.minuten,
    Map<String, double>? mengen,
    bool? erinnern,
  }) : id = id ?? neueId(),
       mengen = mengen ?? {},
       erinnern = erinnern ?? erinnernStandard(art);

  final String id;
  EintragArt art;
  String name;
  String hinweis;

  /// Uhrzeit als Minuten seit Mitternacht (07:45 = 465).
  int minuten;

  /// Nur bei Shakes: geplante Gramm je Zutat (Schlüssel = Zutat-id).
  Map<String, double> mengen;

  /// Ob zu dieser Zeile eine Erinnerung kommt.
  bool erinnern;

  /// Von Haus aus erinnern alle Zeilen außer eigenen Einträgen wie Tee.
  static bool erinnernStandard(EintragArt art) => art != EintragArt.eigener;

  String get uhrzeit =>
      '${(minuten ~/ 60).toString().padLeft(2, '0')}:'
      '${(minuten % 60).toString().padLeft(2, '0')}';

  PlanEintrag kopie() => PlanEintrag(
    id: id,
    art: art,
    name: name,
    hinweis: hinweis,
    minuten: minuten,
    mengen: Map.of(mengen),
    erinnern: erinnern,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'art': art.name,
    'name': name,
    'hinweis': hinweis,
    'minuten': minuten,
    'mengen': mengen,
    'erinnern': erinnern,
  };

  factory PlanEintrag.fromJson(Map<String, dynamic> json) => PlanEintrag(
    id: json['id'] as String,
    art: EintragArt.values.byName(json['art'] as String),
    name: json['name'] as String,
    hinweis: json['hinweis'] as String? ?? '',
    minuten: json['minuten'] as int,
    mengen: _mengenAusJson(json['mengen']),
    // Fehlt in Dateien von vor den Erinnerungen.
    erinnern: json['erinnern'] as bool?,
  );
}

Map<String, double> _mengenAusJson(Object? json) =>
    (json as Map<String, dynamic>? ?? {}).map(
      (zutatId, gramm) => MapEntry(zutatId, (gramm as num).toDouble()),
    );

/// Kalorien einer Shake-Mischung: Gramm × kcal pro 100 g ÷ 100, aufsummiert.
/// Zutaten, die es nicht mehr gibt, zählen nicht mit.
double kalorien(Map<String, double> mengen, List<Zutat> zutaten) {
  var summe = 0.0;
  for (final zutat in zutaten) {
    summe += (mengen[zutat.id] ?? 0) * zutat.kcalPro100g / 100;
  }
  return summe;
}

/// Welche Aminosäuren zusätzlich zum Shake genommen werden.
/// Presslinge stehen als Hinweis am Shake, SMAP-Pulver ist eine Zutat.
enum Aminosaeuren { keine, presslinge, smap }

/// Grundrezept pro Shake für 2000 kcal am Tag mit 3 Shakes (aus dem
/// Fastenguide, ohne Markennamen). Die kcal pro 100 g hängen vom Produkt
/// ab und werden im Einrichtungsassistenten abgefragt.
const grundrezept = [
  (name: 'Kollagenhydrolysat', gramm: 70.0),
  (name: 'Maltodextrin', gramm: 55.0),
  (name: 'MCT-Öl', gramm: 20.0),
];

/// Wie viele EAA-Presslinge zu jedem Shake gehören. Im Guide sind es
/// 12 am Tag bei 2000 kcal, mit dem Tagesziel im gleichen Verhältnis.
int presslingeProShake(Einstellungen e) {
  final proTag = (e.tagesziel * 12 / 2000).round();
  return (proTag / e.shakesProTag).round().clamp(1, 99);
}

/// Was an einer Zeile zusätzlich zu ihrem Hinweis steht, z. B.
/// „+ 4 EAA-Presslinge“ an jedem Shake. Sonst null.
String? zusatzHinweis(PlanEintrag eintrag, Einstellungen e) =>
    eintrag.art == EintragArt.shake && e.aminosaeuren == Aminosaeuren.presslinge
    ? '+ ${presslingeProShake(e)} EAA-Presslinge'
    : null;

/// Hinweis einer Zeile, ergänzt um den Zusatz, z. B.
/// „Schluckweise über 2 h trinken · + 4 EAA-Presslinge“.
String hinweisMitZusatz(PlanEintrag eintrag, Einstellungen e) => [
  if (eintrag.hinweis.isNotEmpty) eintrag.hinweis,
  ?zusatzHinweis(eintrag, e),
].join(' · ');

/// Alles, was in den Einstellungen festgelegt wird.
class Einstellungen {
  Einstellungen({
    this.tagesziel = 2000,
    this.shakesProTag = 3,
    this.testtag = 15,
    this.hungerAbfragen = true,
    this.schlafAbfragen = true,
    this.aminosaeuren = Aminosaeuren.keine,
    this.erinnerungenAn = true,
    this.ruhezeitAn = false,
    this.ruheVon = 23 * 60,
    this.ruheBis = 7 * 60,
    List<Zutat>? zutaten,
  }) : zutaten = zutaten ?? [];

  /// Tagesziel in kcal.
  int tagesziel;
  int shakesProTag;

  /// An welchem Diät-Tag getestet wird. Danach richten sich die Meilensteine.
  int testtag;
  bool hungerAbfragen;
  bool schlafAbfragen;
  Aminosaeuren aminosaeuren;

  /// Hauptschalter für alle Erinnerungen.
  bool erinnerungenAn;

  /// Ob es eine Ruhezeit gibt. Von Haus aus nicht, weil der Tagesplan
  /// früh morgens und abends Einträge hat.
  bool ruhezeitAn;

  /// Ruhezeit in Minuten seit Mitternacht, z. B. 23:00 bis 07:00.
  /// In dieser Zeit kommen keine Erinnerungen.
  int ruheVon;
  int ruheBis;

  /// Ob eine Uhrzeit (Minuten seit Mitternacht) in der Ruhezeit liegt.
  /// Die Ruhezeit darf über Mitternacht gehen. Sind Anfang und Ende
  /// gleich, gibt es keine Ruhezeit.
  bool inRuhezeit(int minuten) => !ruhezeitAn
      ? false
      : ruheVon <= ruheBis
      ? minuten >= ruheVon && minuten < ruheBis
      : minuten >= ruheVon || minuten < ruheBis;

  List<Zutat> zutaten;

  Map<String, dynamic> toJson() => {
    'tagesziel': tagesziel,
    'shakesProTag': shakesProTag,
    'testtag': testtag,
    'hungerAbfragen': hungerAbfragen,
    'schlafAbfragen': schlafAbfragen,
    'aminosaeuren': aminosaeuren.name,
    'erinnerungenAn': erinnerungenAn,
    'ruhezeitAn': ruhezeitAn,
    'ruheVon': ruheVon,
    'ruheBis': ruheBis,
    'zutaten': zutaten.map((z) => z.toJson()).toList(),
  };

  factory Einstellungen.fromJson(Map<String, dynamic> json) => Einstellungen(
    tagesziel: json['tagesziel'] as int,
    shakesProTag: json['shakesProTag'] as int,
    testtag: json['testtag'] as int,
    hungerAbfragen: json['hungerAbfragen'] as bool,
    schlafAbfragen: json['schlafAbfragen'] as bool,
    aminosaeuren:
        Aminosaeuren.values.asNameMap()[json['aminosaeuren']] ??
        Aminosaeuren.keine,
    erinnerungenAn: json['erinnerungenAn'] as bool? ?? true,
    // Dateien von vor dem Schalter hatten die Ruhezeit immer an. So bleibt
    // es, bis man sie in den Einstellungen ausschaltet.
    ruhezeitAn: json['ruhezeitAn'] as bool? ?? true,
    ruheVon: json['ruheVon'] as int? ?? 23 * 60,
    ruheBis: json['ruheBis'] as int? ?? 7 * 60,
    zutaten: (json['zutaten'] as List)
        .map((z) => Zutat.fromJson(z as Map<String, dynamic>))
        .toList(),
  );
}

/// Ein Durchgang der Diät, von Tag 1 bis zum Abschließen.
class Durchgang {
  Durchgang({
    String? id,
    required this.start,
    this.abgeschlossenAm,
    this.ergebnisNotiz = '',
  }) : id = id ?? neueId();

  final String id;

  /// Datum von Tag 1, z. B. "2026-11-02".
  final String start;

  /// Datum, an dem die Diät abgeschlossen wurde, sonst null.
  String? abgeschlossenAm;

  /// Freie Notiz zum Testergebnis, optional.
  String ergebnisNotiz;

  bool get abgeschlossen => abgeschlossenAm != null;

  /// Der wievielte Diät-Tag ein Datum ist (Startdatum = Tag 1).
  int tagNummer(String datum) =>
      datumAusText(datum).difference(datumAusText(start)).inDays + 1;

  Map<String, dynamic> toJson() => {
    'id': id,
    'start': start,
    'abgeschlossenAm': abgeschlossenAm,
    'ergebnisNotiz': ergebnisNotiz,
  };

  factory Durchgang.fromJson(Map<String, dynamic> json) => Durchgang(
    id: json['id'] as String,
    start: json['start'] as String,
    abgeschlossenAm: json['abgeschlossenAm'] as String?,
    ergebnisNotiz: json['ergebnisNotiz'] as String? ?? '',
  );
}

/// „Wie geht es dir?“ für einen Tag. null heißt: keine Angabe.
class Befinden {
  Befinden({
    this.energie,
    this.bauch,
    this.stuhlgang,
    this.hunger,
    this.schlaf,
    this.notizen = '',
  });

  int? energie;
  int? bauch;
  String? stuhlgang;
  int? hunger;
  int? schlaf;
  String notizen;

  Map<String, dynamic> toJson() => {
    'energie': energie,
    'bauch': bauch,
    'stuhlgang': stuhlgang,
    'hunger': hunger,
    'schlaf': schlaf,
    'notizen': notizen,
  };

  factory Befinden.fromJson(Map<String, dynamic> json) => Befinden(
    energie: json['energie'] as int?,
    bauch: json['bauch'] as int?,
    stuhlgang: json['stuhlgang'] as String?,
    hunger: json['hunger'] as int?,
    schlaf: json['schlaf'] as int?,
    notizen: json['notizen'] as String? ?? '',
  );
}

/// Ein einzelner Kalendertag mit allem, was an dem Tag passiert ist.
class TagEintrag {
  TagEintrag({
    required this.datum,
    required this.durchgangId,
    required this.plan,
    Set<String>? erledigt,
    Map<String, Map<String, double>>? istMengen,
    this.abgeschlossen = false,
    this.funkenGezeigt = false,
    Befinden? befinden,
  }) : erledigt = erledigt ?? {},
       istMengen = istMengen ?? {},
       befinden = befinden ?? Befinden();

  /// Datum, z. B. "2026-11-02".
  final String datum;
  String durchgangId;

  /// Der Plan dieses Tages. Beim Anlegen eine Kopie der Vorlage, danach
  /// nur für diesen Tag änderbar. So bleiben alte Tage unverändert, auch
  /// wenn die Vorlage später angepasst wird.
  List<PlanEintrag> plan;

  /// Kennungen der abgehakten Plan-Einträge.
  Set<String> erledigt;

  /// Tatsächlich abgemessene Mengen je Shake (Plan-Eintrag-id → Zutat-id → Gramm).
  /// Fehlt ein Shake hier, gelten die geplanten Mengen.
  Map<String, Map<String, double>> istMengen;

  bool abgeschlossen;

  /// Damit die Funken-Animation nur ein einziges Mal kommt.
  bool funkenGezeigt;
  Befinden befinden;

  /// Mengen, die für einen Shake gelten: Ist-Mengen, sonst die geplanten.
  Map<String, double> mengenFuer(PlanEintrag shake) =>
      istMengen[shake.id] ?? shake.mengen;

  Map<String, dynamic> toJson() => {
    'datum': datum,
    'durchgangId': durchgangId,
    'plan': plan.map((e) => e.toJson()).toList(),
    'erledigt': erledigt.toList(),
    'istMengen': istMengen,
    'abgeschlossen': abgeschlossen,
    'funkenGezeigt': funkenGezeigt,
    'befinden': befinden.toJson(),
  };

  factory TagEintrag.fromJson(Map<String, dynamic> json) => TagEintrag(
    datum: json['datum'] as String,
    durchgangId: json['durchgangId'] as String,
    plan: (json['plan'] as List)
        .map((e) => PlanEintrag.fromJson(e as Map<String, dynamic>))
        .toList(),
    erledigt: (json['erledigt'] as List).cast<String>().toSet(),
    istMengen: (json['istMengen'] as Map<String, dynamic>).map(
      (shakeId, mengen) => MapEntry(shakeId, _mengenAusJson(mengen)),
    ),
    abgeschlossen: json['abgeschlossen'] as bool,
    funkenGezeigt: json['funkenGezeigt'] as bool,
    befinden: Befinden.fromJson(json['befinden'] as Map<String, dynamic>),
  );
}

/// Alle Daten der App zusammen. Genau das landet in der Speicherdatei.
class AppDaten {
  AppDaten({
    required this.angelegtAm,
    this.einrichtungFertig = false,
    Einstellungen? einstellungen,
    List<PlanEintrag>? vorlage,
    List<Durchgang>? durchgaenge,
    Map<String, TagEintrag>? tage,
  }) : einstellungen = einstellungen ?? Einstellungen(),
       vorlage = vorlage ?? grundvorlage(),
       durchgaenge = durchgaenge ?? [],
       tage = tage ?? {};

  /// Version des Dateiformats, damit spätere App-Versionen alte Dateien
  /// erkennen und umwandeln können.
  static const formatVersion = 1;

  /// Wann die App zum ersten Mal gestartet wurde.
  final DateTime angelegtAm;

  /// Ob der Einrichtungsassistent schon durchlaufen wurde.
  bool einrichtungFertig;
  Einstellungen einstellungen;

  /// Der Tagesplan, der für neue Tage kopiert wird.
  List<PlanEintrag> vorlage;
  List<Durchgang> durchgaenge;

  /// Alle Tage, nach Datum ("2026-11-02").
  Map<String, TagEintrag> tage;

  /// Der Durchgang, der gerade läuft (oder zuletzt lief), sonst null.
  Durchgang? get aktuellerDurchgang =>
      durchgaenge.isEmpty ? null : durchgaenge.last;

  Map<String, dynamic> toJson() => {
    'format': 'elemental-daily',
    'version': formatVersion,
    'angelegtAm': angelegtAm.toIso8601String(),
    'einrichtungFertig': einrichtungFertig,
    'einstellungen': einstellungen.toJson(),
    'vorlage': vorlage.map((e) => e.toJson()).toList(),
    'durchgaenge': durchgaenge.map((d) => d.toJson()).toList(),
    'tage': tage.map((datum, tag) => MapEntry(datum, tag.toJson())),
  };

  factory AppDaten.fromJson(Map<String, dynamic> json) {
    if (json['format'] != 'elemental-daily') {
      throw const FormatException('Keine Elemental-Daily-Datei');
    }
    if ((json['version'] as int) > formatVersion) {
      throw const FormatException('Datei stammt aus einer neueren App-Version');
    }
    return AppDaten(
      angelegtAm: DateTime.parse(json['angelegtAm'] as String),
      einrichtungFertig: json['einrichtungFertig'] as bool,
      einstellungen: Einstellungen.fromJson(
        json['einstellungen'] as Map<String, dynamic>,
      ),
      vorlage: (json['vorlage'] as List)
          .map((e) => PlanEintrag.fromJson(e as Map<String, dynamic>))
          .toList(),
      durchgaenge: (json['durchgaenge'] as List)
          .map((d) => Durchgang.fromJson(d as Map<String, dynamic>))
          .toList(),
      tage: (json['tage'] as Map<String, dynamic>).map(
        (datum, tag) =>
            MapEntry(datum, TagEintrag.fromJson(tag as Map<String, dynamic>)),
      ),
    );
  }
}

/// Startpunkt für den Tagesplan, bevor die Nutzerin ihren eigenen anlegt:
/// der Beispiel-Tagesablauf aus dem Fastenguide. Ohne Mengen: Die kommen
/// aus dem Einrichtungsassistenten.
List<PlanEintrag> grundvorlage() {
  const shakeHinweis = 'Schluckweise über 2 h trinken';
  const binderHinweis = 'Mit einem Glas Wasser nehmen';
  return [
    PlanEintrag(
      art: EintragArt.elektrolyte,
      name: 'Elektrolyte + Biofilmlöser',
      minuten: 6 * 60,
    ),
    PlanEintrag(
      art: EintragArt.shake,
      name: 'Shake 1',
      hinweis: shakeHinweis,
      minuten: 6 * 60 + 15,
    ),
    PlanEintrag(
      art: EintragArt.binder,
      name: 'Binder 1',
      hinweis: binderHinweis,
      minuten: 10 * 60 + 15,
    ),
    PlanEintrag(
      art: EintragArt.shake,
      name: 'Shake 2',
      hinweis: shakeHinweis,
      minuten: 12 * 60 + 15,
    ),
    PlanEintrag(
      art: EintragArt.binder,
      name: 'Binder 2',
      hinweis: binderHinweis,
      minuten: 16 * 60 + 15,
    ),
    PlanEintrag(
      art: EintragArt.shake,
      name: 'Shake 3',
      hinweis: shakeHinweis,
      minuten: 18 * 60 + 15,
    ),
    PlanEintrag(
      art: EintragArt.elektrolyte,
      name: 'Elektrolyte + Biofilmlöser',
      minuten: 21 * 60,
    ),
  ];
}
