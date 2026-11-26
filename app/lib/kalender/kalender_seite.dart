// Der Kalender nach dem Entwurf Minz-Kalender: keine Kalorien, nur
// Farben für angefangene und geschaffte Tage, Sternchen, Funken beim
// ersten Anschauen eines geschafften Tages und Baktis Meilenstein.

import 'dart:math';

import 'package:flutter/material.dart';

import '../daten/modell.dart';
import '../design.dart';
import '../heute/bakti.dart';
import '../heute/bakti_spruch.dart';
import '../heute/heute_seite.dart';
import '../zustand.dart';
import 'meilensteine.dart';

const _monate = [
  'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', //
  'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember',
];
const _wochentage = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

/// Seite, die dem aktuellen Monat entspricht. Groß genug, um praktisch
/// endlos zurück und vor zu blättern.
const _heutigeSeite = 1200;
const _zeilenHoehe = 48.0;

class KalenderSeite extends StatefulWidget {
  const KalenderSeite({
    super.key,
    required this.zustand,
    required this.sichtbar,
    this.onHeuteOeffnen,
  });

  final AppZustand zustand;

  /// Funken nur abspielen, wenn der Kalender auch zu sehen ist.
  final bool sichtbar;

  /// Tippen auf heute wechselt zum Bereich „Heute“.
  final VoidCallback? onHeuteOeffnen;

  @override
  State<KalenderSeite> createState() => _KalenderSeiteState();
}

class _KalenderSeiteState extends State<KalenderSeite> {
  final _seiten = PageController(initialPage: _heutigeSeite);
  int _seite = _heutigeSeite;

  @override
  void dispose() {
    _seiten.dispose();
    super.dispose();
  }

  /// Jahr und Monat zu einer Seite.
  (int, int) _monatAuf(int seite) {
    final jetzt = widget.zustand.jetzt;
    final gesamt = jetzt.year * 12 + jetzt.month - 1 + seite - _heutigeSeite;
    return (gesamt ~/ 12, gesamt % 12 + 1);
  }

  /// Solange ein Tag offen ist, liegt der Kalender verdeckt darunter.
  bool _tagOffen = false;

  /// Öffnet einen Tag: heute im Bereich „Heute“, andere Tage als eigene
  /// Seite zum Nachtragen oder als Vorschau.
  Future<void> _tagOeffnen(String datum) async {
    final zustand = widget.zustand;
    if (datum == zustand.heuteDatum && !zustand.durchgang.abgeschlossen) {
      widget.onHeuteOeffnen?.call();
      return;
    }
    setState(() => _tagOffen = true);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HeuteSeite(zustand: zustand, datum: datum),
      ),
    );
    // Zurück im Kalender: Ist der Tag jetzt geschafft, kommen die Funken.
    if (mounted) setState(() => _tagOffen = false);
  }

  void _blaettern(int um) => _seiten.animateToPage(
    _seite + um,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.zustand,
      builder: (context, _) {
        final zustand = widget.zustand;
        final (jahr, monat) = _monatAuf(_seite);
        final einstellungen = zustand.daten.einstellungen;
        final abgeschlossen = zustand.abgeschlosseneTage;
        final meilenstein = zustand.durchgang.abgeschlossen
            ? (
                titel: 'Diät geschafft!',
                text:
                    'Du hast es wirklich durchgezogen. '
                    'Ich bin so stolz auf dich!',
              )
            : meilensteinFuer(
                tagNummer: zustand.heuteTagNummer,
                abgeschlossen: abgeschlossen,
                testtag: einstellungen.testtag,
              );

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      jahr == zustand.jetzt.year
                          ? _monate[monat - 1]
                          : '${_monate[monat - 1]} $jahr',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  if (_seite != _heutigeSeite)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TextButton(
                        onPressed: () => _blaettern(_heutigeSeite - _seite),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: gruen,
                          textStyle: const TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        child: const Text('Heute'),
                      ),
                    ),
                  _RundKnopf(
                    zeichen: '‹',
                    label: 'Vorheriger Monat',
                    onTap: () => _blaettern(-1),
                  ),
                  const SizedBox(width: 8),
                  _RundKnopf(
                    zeichen: '›',
                    label: 'Nächster Monat',
                    onTap: () => _blaettern(1),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (final w in _wochentage)
                          Expanded(
                            child: Text(
                              w,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: gedaempft,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 6 * _zeilenHoehe,
                      child: PageView.builder(
                        controller: _seiten,
                        onPageChanged: (s) => setState(() => _seite = s),
                        itemBuilder: (context, seite) {
                          final (j, m) = _monatAuf(seite);
                          return _Monat(
                            jahr: j,
                            monat: m,
                            zustand: zustand,
                            sichtbar:
                                widget.sichtbar &&
                                seite == _seite &&
                                !_tagOffen,
                            onTagOeffnen: _tagOeffnen,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 4),
                    const _Legende(),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _MeilensteinKarte(
                meilenstein: meilenstein,
                abgeschlossen: abgeschlossen,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RundKnopf extends StatelessWidget {
  const _RundKnopf({
    required this.zeichen,
    required this.label,
    required this.onTap,
  });

  final String zeichen;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: Text(
                zeichen,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Monat extends StatelessWidget {
  const _Monat({
    required this.jahr,
    required this.monat,
    required this.zustand,
    required this.sichtbar,
    required this.onTagOeffnen,
  });

  final int jahr;
  final int monat;
  final AppZustand zustand;
  final bool sichtbar;
  final void Function(String datum) onTagOeffnen;

  @override
  Widget build(BuildContext context) {
    // Ohne Uhrzeit rechnen, damit die Zeitumstellung nichts verschiebt.
    final erster = DateTime.utc(jahr, monat);
    final leerVorne = erster.weekday - 1;
    final tageImMonat = DateTime.utc(jahr, monat + 1, 0).day;
    final zellen = [
      for (var i = 0; i < leerVorne; i++) null,
      for (var t = 1; t <= tageImMonat; t++) t,
    ];
    return Column(
      children: [
        for (var zeile = 0; zeile * 7 < zellen.length; zeile++)
          SizedBox(
            height: _zeilenHoehe,
            child: Row(
              children: [
                for (var spalte = 0; spalte < 7; spalte++)
                  Expanded(
                    child: switch (zellen.elementAtOrNull(zeile * 7 + spalte)) {
                      null => const SizedBox(),
                      final t => _TagZelle(
                        datum: datumText(DateTime.utc(jahr, monat, t)),
                        zahl: t,
                        zustand: zustand,
                        sichtbar: sichtbar,
                        onTagOeffnen: onTagOeffnen,
                      ),
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

bool _hatEintraege(TagEintrag tag) {
  final b = tag.befinden;
  return tag.erledigt.isNotEmpty ||
      tag.istMengen.isNotEmpty ||
      b.energie != null ||
      b.bauch != null ||
      b.hunger != null ||
      b.schlaf != null ||
      b.stuhlgang != null ||
      b.notizen.isNotEmpty;
}

class _TagZelle extends StatelessWidget {
  const _TagZelle({
    required this.datum,
    required this.zahl,
    required this.zustand,
    required this.sichtbar,
    required this.onTagOeffnen,
  });

  final String datum;
  final int zahl;
  final AppZustand zustand;
  final bool sichtbar;
  final void Function(String datum) onTagOeffnen;

  @override
  Widget build(BuildContext context) {
    final tag = zustand.daten.tage[datum];
    final geschafft = tag?.abgeschlossen ?? false;
    final angefangen = !geschafft && tag != null && _hatEintraege(tag);
    final heute = datum == zustand.heuteDatum;
    final testtag = zustand.daten.einstellungen.testtag;
    final nummer = zustand.durchgang.tagNummer(datum);
    // Nach dem Abschluss der Diät keine Test- und Wartemarken mehr.
    final ende = zustand.durchgang.abgeschlossenAm;
    final nachEnde = ende != null && datum.compareTo(ende) > 0;
    final abschlusstag = datum == ende;
    final istTesttag = nummer == testtag && !nachEnde && !abschlusstag;
    final wartetag =
        nummer > testtag &&
        nummer <= testtag + wartetage &&
        !nachEnde &&
        !abschlusstag;
    final funken = sichtbar && geschafft && !tag!.funkenGezeigt;

    final beschreibung = [
      '$zahl.',
      if (geschafft) 'geschafft',
      if (angefangen) 'angefangen',
      if (heute) 'heute',
      if (istTesttag) 'Testtag',
      if (wartetag) 'Warten aufs Ergebnis',
      if (abschlusstag) 'Diät abgeschlossen',
    ].join(', ');

    final oeffnen = zustand.kannTagOeffnen(datum);

    return Semantics(
      label: beschreibung,
      button: oeffnen,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: oeffnen ? () => onTagOeffnen(datum) : null,
        child: Center(
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: geschafft
                        ? gruen
                        : angefangen
                        ? mintHell
                        : null,
                    border: angefangen
                        ? Border.all(color: const Color(0xFF9ED9BA), width: 2)
                        : null,
                  ),
                  child: Text(
                    '$zahl',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: geschafft ? Colors.white : dunkelgruen,
                    ),
                  ),
                ),
                // Heute: Korallen-Rand mit etwas Abstand.
                if (heute)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: koralle, width: 3),
                    ),
                  ),
                // Wartetage: sanfter, gestrichelter Rahmen.
                if (wartetag && !heute)
                  const CustomPaint(
                    size: Size(44, 44),
                    painter: _Gestrichelt(),
                  ),
                if (geschafft)
                  const Positioned(
                    top: -2,
                    right: -1,
                    child: CustomPaint(size: Size(14, 14), painter: _Stern()),
                  ),
                if (istTesttag)
                  const Positioned(
                    bottom: -3,
                    right: -3,
                    child: _TesttagSymbol(),
                  ),
                if (abschlusstag)
                  const Positioned(
                    bottom: -3,
                    right: -3,
                    child: _PokalSymbol(),
                  ),
                if (funken)
                  _Funken(onFertig: () => zustand.funkenAbgespielt(datum)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TesttagSymbol extends StatelessWidget {
  const _TesttagSymbol();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: const BoxDecoration(color: koralle, shape: BoxShape.circle),
      child: const Icon(Icons.science_rounded, size: 12, color: Colors.white),
    );
  }
}

/// Pokal für den letzten Tag der Diät.
class _PokalSymbol extends StatelessWidget {
  const _PokalSymbol();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: gelb,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: const Icon(Icons.emoji_events_rounded, size: 13, color: gelbText),
    );
  }
}

/// Das gelbe Sternchen aus dem Entwurf (Raster 24 × 24).
class _Stern extends CustomPainter {
  const _Stern();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stern = Path()
      ..moveTo(12, 1)
      ..lineTo(15, 9)
      ..lineTo(23, 12)
      ..lineTo(15, 15)
      ..lineTo(12, 23)
      ..lineTo(9, 15)
      ..lineTo(1, 12)
      ..lineTo(9, 9)
      ..close();
    canvas
      ..drawPath(stern, Paint()..color = gelb)
      ..drawPath(
        stern,
        Paint()
          ..color = dunkelgruen
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_Stern alt) => false;
}

class _Gestrichelt extends CustomPainter {
  const _Gestrichelt();

  @override
  void paint(Canvas canvas, Size size) {
    final pinsel = Paint()
      ..color = const Color(0xFF9ED9BA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final kreis = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - 1,
    );
    // Kleine Kreise (Legende) mit weniger Strichen, sonst wirken sie durchgezogen.
    final striche = size.width > 30 ? 16 : 6;
    for (var i = 0; i < striche; i++) {
      canvas.drawArc(kreis, i * 2 * pi / striche, pi / striche, false, pinsel);
    }
  }

  @override
  bool shouldRepaint(_Gestrichelt alt) => false;
}

/// Einmalige Funken rund um einen gerade geschafften Tag.
class _Funken extends StatefulWidget {
  const _Funken({required this.onFertig});

  final VoidCallback onFertig;

  @override
  State<_Funken> createState() => _FunkenState();
}

class _FunkenState extends State<_Funken> with SingleTickerProviderStateMixin {
  late final _lauf =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1400),
        )
        ..forward().whenComplete(() {
          if (mounted) widget.onFertig();
        });

  @override
  void dispose() {
    _lauf.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _lauf,
        builder: (context, _) => CustomPaint(
          size: const Size(74, 74),
          painter: _FunkenMaler(Curves.easeOut.transform(_lauf.value)),
        ),
      ),
    );
  }
}

class _FunkenMaler extends CustomPainter {
  _FunkenMaler(this.t);

  /// Fortschritt von 0 bis 1.
  final double t;

  static const _farben = [koralle, gelb, baktiMint];

  @override
  void paint(Canvas canvas, Size size) {
    final mitte = size.center(Offset.zero);
    final deckkraft = t < 0.7 ? 1.0 : (1 - t) / 0.3;
    for (var i = 0; i < 8; i++) {
      final winkel = i * pi / 4 - pi / 2;
      final abstand = 14 + 24 * t;
      final punkt = mitte + Offset(cos(winkel), sin(winkel)) * abstand;
      final r = (i.isEven ? 6.0 : 4.0) * (0.6 + 0.4 * sin(t * pi));
      final funke = Path()
        ..moveTo(punkt.dx, punkt.dy - r)
        ..lineTo(punkt.dx + r * 0.3, punkt.dy - r * 0.3)
        ..lineTo(punkt.dx + r, punkt.dy)
        ..lineTo(punkt.dx + r * 0.3, punkt.dy + r * 0.3)
        ..lineTo(punkt.dx, punkt.dy + r)
        ..lineTo(punkt.dx - r * 0.3, punkt.dy + r * 0.3)
        ..lineTo(punkt.dx - r, punkt.dy)
        ..lineTo(punkt.dx - r * 0.3, punkt.dy - r * 0.3)
        ..close();
      canvas.drawPath(
        funke,
        Paint()..color = _farben[i % 3].withValues(alpha: deckkraft),
      );
    }
  }

  @override
  bool shouldRepaint(_FunkenMaler alt) => alt.t != t;
}

class _Legende extends StatelessWidget {
  const _Legende();

  @override
  Widget build(BuildContext context) {
    const stil = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w800,
      color: gedaempft,
    );
    Widget punkt({Color? farbe, Border? rand, Widget? kind}) => Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: farbe,
        border: rand,
      ),
      child: kind,
    );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final (zeichen, text) in [
          (
            punkt(
              farbe: mintHell,
              rand: Border.all(color: const Color(0xFF9ED9BA), width: 2),
            ),
            'Angefangen',
          ),
          (punkt(farbe: gruen), 'Geschafft'),
          (const _TesttagSymbol(), 'Testtag'),
          (const _PokalSymbol(), 'Abschluss'),
          (
            const CustomPaint(size: Size(16, 16), painter: _Gestrichelt()),
            'Warten',
          ),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              zeichen,
              const SizedBox(width: 6),
              Text(text, style: stil),
            ],
          ),
      ],
    );
  }
}

class _MeilensteinKarte extends StatelessWidget {
  const _MeilensteinKarte({
    required this.meilenstein,
    required this.abgeschlossen,
  });

  final Meilenstein meilenstein;
  final int abgeschlossen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: koralle,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Bakti(
            stimmung: abgeschlossen > 0
                ? BaktiStimmung.feiert
                : BaktiStimmung.froehlich,
            breite: 64,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meilenstein.titel,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: koralleText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  meilenstein.text,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: koralleText,
                    height: 1.35,
                  ),
                ),
                if (abgeschlossen > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    abgeschlossen == 1
                        ? '1 Tag geschafft'
                        : '$abgeschlossen Tage geschafft',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: koralleTextGedaempft,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
