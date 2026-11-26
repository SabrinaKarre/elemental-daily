// Die Tagesansicht nach dem Entwurf Minzgarten-Heute.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../abschluss/abschluss_seite.dart';
import '../daten/modell.dart';
import '../design.dart';
import '../zustand.dart';
import 'bakti.dart';
import '../zahlen.dart';
import '../zutaten_bearbeiten.dart';
import 'bakti_spruch.dart';
import 'befinden_karte.dart';
import 'eintrag_bearbeiten.dart';

/// Wie ein Tag gezeigt wird: heute ganz normal, vergangene Tage zum
/// Nachtragen (abhaken, Mengen, Befinden, aber Zeilen und Uhrzeiten
/// bleiben fest), künftige Tage nur als Vorschau.
enum TagArt { heute, nachtragen, vorschau }

class HeuteSeite extends StatefulWidget {
  const HeuteSeite({super.key, required this.zustand, this.datum});

  final AppZustand zustand;

  /// Ein anderer Tag aus dem Kalender. Ohne Angabe heute, dann ohne
  /// Zurück-Knopf.
  final String? datum;

  @override
  State<HeuteSeite> createState() => _HeuteSeiteState();
}

class _HeuteSeiteState extends State<HeuteSeite> {
  late final Timer _minutenTakt;
  bool _erledigteOffen = false;
  int _hopfer = 0;

  @override
  void initState() {
    super.initState();
    // Jede Minute neu zeichnen: Baktis Spruch hängt von der Uhrzeit ab,
    // und um Mitternacht beginnt ein neuer Tag.
    _minutenTakt = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _minutenTakt.cancel();
    super.dispose();
  }

  String get _datum => widget.datum ?? widget.zustand.heuteDatum;

  TagArt get _art => switch (_datum.compareTo(widget.zustand.heuteDatum)) {
    0 => TagArt.heute,
    < 0 => TagArt.nachtragen,
    _ => TagArt.vorschau,
  };

  void _abhaken(PlanEintrag eintrag, {required bool erledigt}) {
    if (erledigt) _hopfer++;
    widget.zustand.abhaken(eintrag.id, erledigt: erledigt, datum: _datum);
  }

  Future<void> _bearbeiten(PlanEintrag eintrag) async {
    final ergebnis = await eintragBearbeiten(
      context,
      eintrag: eintrag,
      neu: false,
      zutaten: widget.zustand.zutaten,
    );
    switch (ergebnis) {
      case Gespeichert(:final eintrag):
        widget.zustand.eintragSpeichern(eintrag);
      case Geloescht():
        _loeschen(eintrag);
      case null:
    }
  }

  void _loeschen(PlanEintrag eintrag) {
    final geloescht = widget.zustand.eintragLoeschen(eintrag.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('„${geloescht.name}“ gelöscht'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Rückgängig',
            onPressed: () => widget.zustand.eintragSpeichern(geloescht),
          ),
        ),
      );
  }

  Future<void> _uhrzeit(PlanEintrag eintrag) async {
    final minuten = await uhrzeitWaehlen(context, eintrag.minuten);
    if (minuten != null) widget.zustand.uhrzeitAendern(eintrag.id, minuten);
  }

  /// Fügt einen Eintrag vor [danach] ein (oder ans Ende, wenn null).
  /// Die Uhrzeit liegt mittig zwischen den Nachbarn, auf 5 Minuten gerundet.
  Future<void> _einfuegen(List<PlanEintrag> plan, PlanEintrag? danach) async {
    final stelle = danach == null ? plan.length : plan.indexOf(danach);
    final vorher = stelle > 0 ? plan[stelle - 1].minuten : null;
    final minuten = switch ((vorher, danach?.minuten)) {
      (null, null) => 8 * 60,
      (final v?, null) => (v + 30).clamp(0, 24 * 60 - 5),
      (null, final n?) => (n - 30).clamp(0, n),
      (final v?, final n?) => ((v + n) / 2 / 5).round() * 5,
    };
    final ersterShake = plan
        .where((e) => e.art == EintragArt.shake)
        .firstOrNull;
    final neu = PlanEintrag(
      art: EintragArt.eigener,
      name: '',
      minuten: minuten,
      mengen: ersterShake == null ? null : Map.of(ersterShake.mengen),
    );
    final ergebnis = await eintragBearbeiten(
      context,
      eintrag: neu,
      neu: true,
      zutaten: widget.zustand.zutaten,
    );
    if (ergebnis case Gespeichert(:final eintrag)) {
      widget.zustand.eintragSpeichern(eintrag);
    }
  }

  Future<void> _zutatenAnlegen() async {
    final z = widget.zustand;
    final rezept = await zutatenBearbeiten(
      context,
      zutaten: z.zutaten,
      gramm: z.rezeptProShake,
      tagesziel: z.daten.einstellungen.tagesziel,
      shakesProTag: z.daten.einstellungen.shakesProTag,
      vorschlag: grundrezeptVorschlag(z.daten.einstellungen.aminosaeuren),
    );
    if (rezept != null) z.rezeptSpeichern(rezept.zutaten, rezept.gramm);
  }

  void _alsVorlageSpeichern() {
    widget.zustand.alsVorlageSpeichern();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Gespeichert. Ab morgen gilt dieser Plan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.zustand,
      builder: (context, _) {
        final zustand = widget.zustand;
        final art = _art;
        final heute = art == TagArt.heute;
        final tag = zustand.tag(_datum);
        final plan = zustand.sortierterPlan(tag);
        final erledigte = plan
            .where((e) => tag.erledigt.contains(e.id))
            .toList();
        final offene = plan.where((e) => !tag.erledigt.contains(e.id)).toList();
        final jetzt = zustand.jetzt;
        final minutenJetzt = jetzt.hour * 60 + jetzt.minute;
        final BaktiSpruch spruch = art == TagArt.vorschau
            ? (
                titel: 'Vorschau',
                text:
                    'So sieht dein Plan an diesem Tag aus. Abhaken kannst '
                    'du, wenn der Tag da ist.',
                stimmung: BaktiStimmung.froehlich,
              )
            : baktiSpruch(
                erledigt: erledigte.length,
                gesamt: plan.length,
                // Erst wenn auch der letzte Eintrag des Tages über eine
                // Stunde her ist, nicht schon, wenn nur der letzte offene
                // vorbei ist. Vergangene Tage sind ganz vorbei.
                allesVorbei:
                    offene.isNotEmpty &&
                    (!heute || plan.last.minuten + 60 < minutenJetzt),
              );
        // Der Punkt in der Korallen-Karte: heute „Als Nächstes“, an
        // vergangenen Tagen „Noch offen“, in der Vorschau keiner.
        final naechster = art == TagArt.vorschau ? null : offene.firstOrNull;

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                22,
                widget.datum == null ? 28 : 8,
                22,
                28,
              ),
              children: [
                if (widget.datum != null) _Zurueck(datum: _datum),
                _Kopf(
                  tagNummer: zustand.tagNummerAm(_datum),
                  erledigt: erledigte.length,
                  gesamt: plan.length,
                ),
                const SizedBox(height: 14),
                _BaktiKarte(
                  spruch: spruch,
                  // Auch Häkchen aus einer Benachrichtigung lassen Bakti hüpfen.
                  hopfer: _hopfer + (heute ? zustand.huepferVonAussen : 0),
                ),
                if (naechster != null) ...[
                  const SizedBox(height: 14),
                  _AlsNaechstes(
                    // Neuer Schlüssel je Eintrag: Die Mengen klappen zu,
                    // sobald der nächste Punkt drankommt.
                    key: ValueKey(naechster.id),
                    eintrag: naechster,
                    hinweis: hinweisMitZusatz(
                      naechster,
                      zustand.daten.einstellungen,
                    ),
                    ueberschrift: heute ? 'ALS NÄCHSTES' : 'NOCH OFFEN',
                    onErledigt: () => _abhaken(naechster, erledigt: true),
                    onBearbeiten: heute ? () => _bearbeiten(naechster) : null,
                    mengen: naechster.art != EintragArt.shake
                        ? null
                        : _IstMengen(
                            zustand: zustand,
                            datum: _datum,
                            shake: naechster,
                            onZutatenAnlegen: _zutatenAnlegen,
                          ),
                  ),
                ],
                const SizedBox(height: 14),
                _Liste(
                  einstellungen: zustand.daten.einstellungen,
                  erledigte: erledigte,
                  offene: naechster == null ? offene : offene.skip(1).toList(),
                  erledigteOffen: _erledigteOffen,
                  onErledigteUmschalten: () =>
                      setState(() => _erledigteOffen = !_erledigteOffen),
                  onAbhaken: art == TagArt.vorschau ? null : _abhaken,
                  // Zeilen und Uhrzeiten ändern geht nur heute.
                  onBearbeiten: heute ? _bearbeiten : null,
                  onUhrzeit: heute ? _uhrzeit : null,
                  onEinfuegenVor: heute
                      ? (danach) => _einfuegen(plan, danach)
                      : null,
                ),
                if (heute && zustand.heuteWeichtVonVorlageAb) ...[
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _alsVorlageSpeichern,
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: const Text('Als Vorlage speichern'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: gruen,
                      backgroundColor: _weiss,
                      side: const BorderSide(
                        color: Color(0xFFB8DCC9),
                        width: 2,
                      ),
                      minimumSize: const Size.fromHeight(52),
                      textStyle: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Deine Änderungen gelten bisher nur für heute.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: gedaempft,
                      ),
                    ),
                  ),
                ],
                if (art != TagArt.vorschau) ...[
                  const SizedBox(height: 14),
                  BefindenKarte(zustand: zustand, datum: _datum),
                ],
                if (heute && zustand.kannAbschliessen) ...[
                  const SizedBox(height: 18),
                  // Sanft, nicht drängend: erst ab dem ersten Wartetag.
                  Center(
                    child: TextButton.icon(
                      onPressed: () =>
                          diaetAbschliessenFragen(context, zustand),
                      icon: const Icon(Icons.emoji_events_outlined),
                      label: const Text('Ergebnis da? Diät abschließen'),
                      style: TextButton.styleFrom(
                        foregroundColor: gruen,
                        textStyle: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

const _weiss = Colors.white;

const _wochentage = [
  'Montag',
  'Dienstag',
  'Mittwoch',
  'Donnerstag',
  'Freitag',
  'Samstag',
  'Sonntag',
];
const _monate = [
  'Januar',
  'Februar',
  'März',
  'April',
  'Mai',
  'Juni',
  'Juli',
  'August',
  'September',
  'Oktober',
  'November',
  'Dezember',
];

/// Kopfzeile für einen Tag aus dem Kalender: Zurück-Knopf und Datum.
class _Zurueck extends StatelessWidget {
  const _Zurueck({required this.datum});

  final String datum;

  @override
  Widget build(BuildContext context) {
    final d = datumAusText(datum);
    return Row(
      children: [
        IconButton(
          tooltip: 'Zurück zum Kalender',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
          style: IconButton.styleFrom(foregroundColor: dunkelgruen),
        ),
        Expanded(
          child: Text(
            '${_wochentage[d.weekday - 1]}, ${d.day}. ${_monate[d.month - 1]}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: gedaempft,
            ),
          ),
        ),
      ],
    );
  }
}

class _Kopf extends StatelessWidget {
  const _Kopf({
    required this.tagNummer,
    required this.erledigt,
    required this.gesamt,
  });

  final int tagNummer;
  final int erledigt;
  final int gesamt;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Tag $tagNummer',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        SizedBox(
          width: 60,
          height: 60,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: _weiss,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.expand(),
              ),
              // Der Ring füllt sich fließend.
              TweenAnimationBuilder<double>(
                tween: Tween(end: gesamt == 0 ? 0 : erledigt / gesamt),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                builder: (context, wert, _) => SizedBox(
                  width: 50,
                  height: 50,
                  child: CircularProgressIndicator(
                    value: wert,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: gelb,
                    backgroundColor: _weiss,
                  ),
                ),
              ),
              Text(
                '$erledigt/$gesamt',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BaktiKarte extends StatelessWidget {
  const _BaktiKarte({required this.spruch, required this.hopfer});

  final BaktiSpruch spruch;
  final int hopfer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: _weiss,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Bakti(stimmung: spruch.stimmung, hopfer: hopfer),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spruch.titel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  spruch.text,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: gedaempft,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlsNaechstes extends StatelessWidget {
  const _AlsNaechstes({
    super.key,
    required this.eintrag,
    required this.hinweis,
    required this.ueberschrift,
    required this.onErledigt,
    required this.onBearbeiten,
    this.mengen,
  });

  final PlanEintrag eintrag;

  /// Hinweis der Zeile samt Zusatz wie „+ 4 EAA-Presslinge“.
  final String hinweis;
  final String ueberschrift;
  final VoidCallback onErledigt;

  /// null: Die Zeile lässt sich hier nicht bearbeiten.
  final VoidCallback? onBearbeiten;

  /// Bei Shakes: der aufklappbare Bereich für die Ist-Mengen.
  final Widget? mengen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: koralle,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_kopfzeile(), ?mengen],
      ),
    );
  }

  Widget _kopfzeile() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onBearbeiten,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$ueberschrift · ${eintrag.uhrzeit}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    color: koralleTextGedaempft,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  eintrag.name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: koralleText,
                  ),
                ),
                if (hinweis.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    hinweis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: koralleTextGedaempft,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _NachgebenderKnopf(
          onTap: onErledigt,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: gelb,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Text(
              'Erledigt',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: gelbText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// „Ist-Mengen anpassen“: tatsächlich abgemessene Gramm eintragen, die
/// Kalorien rechnen sich sofort neu.
class _IstMengen extends StatefulWidget {
  const _IstMengen({
    required this.zustand,
    required this.datum,
    required this.shake,
    required this.onZutatenAnlegen,
  });

  final AppZustand zustand;
  final String datum;
  final PlanEintrag shake;
  final VoidCallback onZutatenAnlegen;

  @override
  State<_IstMengen> createState() => _IstMengenState();
}

class _IstMengenState extends State<_IstMengen> {
  bool _offen = false;

  @override
  Widget build(BuildContext context) {
    const hell = Color(0xFFFFE3DA);
    final zustand = widget.zustand;
    final tag = zustand.tag(widget.datum);
    final zutaten = zustand.zutaten;
    final mengen = tag.mengenFuer(widget.shake);
    final angepasst = tag.istMengen.containsKey(widget.shake.id);
    const klein = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: koralleTextGedaempft,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => setState(() => _offen = !_offen),
          style: TextButton.styleFrom(
            foregroundColor: koralleText,
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            _offen ? 'Mengen zuklappen ▴' : 'Ist-Mengen anpassen ▾',
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              fontWeight: FontWeight.w900,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: !_offen
              ? const SizedBox(width: double.infinity)
              : zutaten.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Lege zuerst deine Zutaten an, dann kannst du hier die abgemessenen Mengen eintragen.',
                        style: klein,
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: widget.onZutatenAnlegen,
                        style: FilledButton.styleFrom(
                          backgroundColor: hell,
                          foregroundColor: koralleText,
                          textStyle: const TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        child: const Text('Zutaten anlegen'),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.6,
                      children: [
                        for (final zutat in zutaten)
                          _GrammFeld(
                            key: ValueKey('${widget.shake.id}-${zutat.id}'),
                            name: zutat.name,
                            gramm: mengen[zutat.id] ?? 0,
                            onGeaendert: (gramm) => zustand.istMengeSetzen(
                              widget.shake.id,
                              zutat.id,
                              gramm,
                              datum: widget.datum,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Dieser Shake: ${kcalText(kalorien(mengen, zutaten))}'
                      '${angepasst ? ' (geplant ${kcalText(kalorien(widget.shake.mengen, zutaten))})' : ''}',
                      style: klein.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text(
                      '${widget.datum == zustand.heuteDatum ? 'Heute' : 'Tag'} '
                      'gesamt: ${kcalText(zustand.kalorienAm(widget.datum))} '
                      'von ${kcalText(zustand.daten.einstellungen.tagesziel.toDouble())}',
                      style: klein,
                    ),
                    Wrap(
                      children: [
                        if (angepasst)
                          TextButton(
                            onPressed: () {
                              zustand.istMengenZuruecksetzen(
                                widget.shake.id,
                                datum: widget.datum,
                              );
                              // Felder neu aufbauen, damit sie die
                              // geplanten Werte zeigen.
                              setState(() {});
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: koralleText,
                              padding: EdgeInsets.zero,
                            ),
                            child: const Text('Geplante Mengen nehmen'),
                          ),
                        TextButton(
                          onPressed: widget.onZutatenAnlegen,
                          style: TextButton.styleFrom(
                            foregroundColor: koralleText,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text('Zutaten bearbeiten'),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Ein Eingabefeld für Gramm auf hellem Korallen-Hintergrund.
class _GrammFeld extends StatefulWidget {
  const _GrammFeld({
    super.key,
    required this.name,
    required this.gramm,
    required this.onGeaendert,
  });

  final String name;
  final double gramm;
  final void Function(double) onGeaendert;

  @override
  State<_GrammFeld> createState() => _GrammFeldState();
}

class _GrammFeldState extends State<_GrammFeld> {
  late final _text = TextEditingController(text: zahlText(widget.gramm));

  @override
  void didUpdateWidget(_GrammFeld alt) {
    super.didUpdateWidget(alt);
    // Von außen geändert (z. B. „Geplante Mengen nehmen“): Feld nachziehen,
    // aber nicht, während gerade getippt wird.
    if (zahlLesen(_text.text) != widget.gramm && widget.gramm != alt.gramm) {
      _text.text = zahlText(widget.gramm);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE3DA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: koralleTextGedaempft,
            ),
          ),
          TextField(
            controller: _text,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: koralleText,
            ),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              suffixText: 'g',
            ),
            onChanged: (text) {
              if (zahlLesen(text) case final gramm?) widget.onGeaendert(gramm);
            },
          ),
        ],
      ),
    );
  }
}

class _Liste extends StatelessWidget {
  const _Liste({
    required this.einstellungen,
    required this.erledigte,
    required this.offene,
    required this.erledigteOffen,
    required this.onErledigteUmschalten,
    required this.onAbhaken,
    required this.onBearbeiten,
    required this.onUhrzeit,
    required this.onEinfuegenVor,
  });

  final Einstellungen einstellungen;
  final List<PlanEintrag> erledigte;

  /// Die offenen Einträge nach dem, der in „Als Nächstes“ steht.
  final List<PlanEintrag> offene;
  final bool erledigteOffen;
  final VoidCallback onErledigteUmschalten;

  // Was null ist, geht an diesem Tag nicht (z. B. in der Vorschau).
  final void Function(PlanEintrag, {required bool erledigt})? onAbhaken;
  final void Function(PlanEintrag)? onBearbeiten;
  final void Function(PlanEintrag)? onUhrzeit;

  /// Neuen Eintrag vor diesem einfügen, bei null ans Ende.
  final void Function(PlanEintrag?)? onEinfuegenVor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _weiss,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (erledigte.isNotEmpty) ...[
            Material(
              color: const Color(0xFFF2FAF5),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onErledigteUmschalten,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.check_rounded, size: 20, color: gruen),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${erledigte.length} erledigt',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: gruen,
                            ),
                          ),
                        ),
                        Icon(
                          erledigteOffen
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: gruen,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: erledigteOffen
                  ? Column(
                      children: [
                        for (final e in erledigte)
                          _ErledigteZeile(
                            eintrag: e,
                            onZurueck: switch (onAbhaken) {
                              final abhaken? => () => abhaken(
                                e,
                                erledigt: false,
                              ),
                              null => null,
                            },
                          ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
          for (final e in offene) ...[
            if (onEinfuegenVor case final einfuegen?)
              _EinfuegeLinie(onTap: () => einfuegen(e)),
            _OffeneZeile(
              eintrag: e,
              hinweis: hinweisMitZusatz(e, einstellungen),
              onAbhaken: switch (onAbhaken) {
                final abhaken? => () => abhaken(e, erledigt: true),
                null => null,
              },
              onBearbeiten: switch (onBearbeiten) {
                final bearbeiten? => () => bearbeiten(e),
                null => null,
              },
              onUhrzeit: switch (onUhrzeit) {
                final uhrzeit? => () => uhrzeit(e),
                null => null,
              },
            ),
          ],
          if (onEinfuegenVor case final einfuegen?)
            _EinfuegeLinie(onTap: () => einfuegen(null)),
        ],
      ),
    );
  }
}

class _ErledigteZeile extends StatelessWidget {
  const _ErledigteZeile({required this.eintrag, required this.onZurueck});

  final PlanEintrag eintrag;
  final VoidCallback? onZurueck;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              eintrag.uhrzeit,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: durchgestrichen,
              ),
            ),
          ),
          Expanded(
            child: Text(
              eintrag.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: durchgestrichen,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          ),
          if (onZurueck != null)
            TextButton(
              onPressed: onZurueck,
              style: TextButton.styleFrom(foregroundColor: gedaempft),
              child: const Text(
                'Zurück',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Trennlinie mit Plus-Knopf zum Einfügen einer neuen Zeile.
class _EinfuegeLinie extends StatelessWidget {
  const _EinfuegeLinie({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const strich = Expanded(
      child: SizedBox(height: 2, child: ColoredBox(color: Color(0xFFEEF5F1))),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Row(
        children: [
          strich,
          Semantics(
            button: true,
            label: 'Zeile einfügen',
            child: _NachgebenderKnopf(
              onTap: onTap,
              // Größere Tippfläche als der sichtbare Knopf.
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _weiss,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFB8DCC9),
                      width: 2,
                    ),
                  ),
                  child: const Icon(Icons.add_rounded, size: 18, color: gruen),
                ),
              ),
            ),
          ),
          strich,
        ],
      ),
    );
  }
}

class _OffeneZeile extends StatelessWidget {
  const _OffeneZeile({
    required this.eintrag,
    required this.hinweis,
    required this.onAbhaken,
    required this.onBearbeiten,
    required this.onUhrzeit,
  });

  final PlanEintrag eintrag;

  /// Hinweis der Zeile samt Zusatz wie „+ 4 EAA-Presslinge“.
  final String hinweis;

  // null: geht an diesem Tag nicht.
  final VoidCallback? onAbhaken;
  final VoidCallback? onBearbeiten;
  final VoidCallback? onUhrzeit;

  @override
  Widget build(BuildContext context) {
    final aussehen = artAussehen(eintrag.art);
    final uhrzeit = Text(
      eintrag.uhrzeit,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: gedaempft,
        decoration: onUhrzeit == null ? null : TextDecoration.underline,
        decorationColor: const Color(0xFFB8DCC9),
      ),
    );
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onBearbeiten,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            if (onAbhaken case final abhaken?) ...[
              Semantics(
                button: true,
                label: '${eintrag.name} abhaken',
                child: _NachgebenderKnopf(
                  onTap: abhaken,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: _weiss,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF9ED9BA),
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: aussehen.hintergrund,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(aussehen.symbol, size: 20, color: aussehen.farbe),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eintrag.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (hinweis.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: infoBlau,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        hinweis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: infoBlauText,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (!eintrag.erinnern)
              const Tooltip(
                message: 'Keine Erinnerung',
                child: Icon(
                  Icons.notifications_off_outlined,
                  size: 16,
                  color: Color(0xFF9ED9BA),
                ),
              ),
            if (onUhrzeit == null)
              Padding(padding: const EdgeInsets.all(8), child: uhrzeit)
            else
              Semantics(
                button: true,
                label: 'Uhrzeit von ${eintrag.name} ändern',
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onUhrzeit,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: uhrzeit,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ein Knopf, der beim Tippen sanft nachgibt.
class _NachgebenderKnopf extends StatefulWidget {
  const _NachgebenderKnopf({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_NachgebenderKnopf> createState() => _NachgebenderKnopfState();
}

class _NachgebenderKnopfState extends State<_NachgebenderKnopf> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _gedrueckt = true),
      onTapUp: (_) => setState(() => _gedrueckt = false),
      onTapCancel: () => setState(() => _gedrueckt = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _gedrueckt ? 0.96 : 1,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
