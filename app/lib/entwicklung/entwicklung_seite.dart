// Die Entwicklung nach dem Entwurf Minz-Entwicklung: Energie als große
// Kurve, Bauch, Hunger und Schlaf als kleine Kurven, dazu Bakti.

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../daten/modell.dart';
import '../design.dart';
import '../heute/bakti.dart';
import '../heute/bakti_spruch.dart';
import '../zustand.dart';
import 'auswertung.dart';
import 'pdf_uebersicht.dart';

const _kurveEnergie = Color(0xFF3FAE7E);
const _kurveBauch = Color(0xFF9A7BD6);
const _kurveHunger = Color(0xFFE5B400);
const _kurveSchlaf = Color(0xFF5B8DEF);
const _rasterLinie = Color(0xFFEEF5F1);
const _wochentage = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

/// Die Messgrößen mit ihren Kurvenfarben, passend zu den Einstellungen.
List<(Messgroesse, Color)> kurvenGroessen(Einstellungen e) => [
  (energie, _kurveEnergie),
  (bauch, _kurveBauch),
  if (e.hungerAbfragen) (hunger, _kurveHunger),
  if (e.schlafAbfragen) (schlaf, _kurveSchlaf),
];

/// Fragt nach den Notizen, erstellt die PDF und öffnet das Android-Fenster
/// zum Speichern oder Verschicken. Auch von der Abschlusskarte benutzt.
Future<void> pdfFuerBetreuung(BuildContext context, AppZustand zustand) async {
  final mitNotizen = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const _PdfFenster(),
  );
  if (mitNotizen == null) return;
  final bytes = await uebersichtPdf(
    daten: zustand.daten,
    durchgang: zustand.durchgang,
    heute: zustand.abschlussOderHeute,
    mitNotizen: mitNotizen,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'elemental-daily-uebersicht-${zustand.heuteDatum}.pdf',
  );
}

class EntwicklungSeite extends StatefulWidget {
  const EntwicklungSeite({super.key, required this.zustand});

  final AppZustand zustand;

  @override
  State<EntwicklungSeite> createState() => _EntwicklungSeiteState();
}

class _EntwicklungSeiteState extends State<EntwicklungSeite> {
  Zeitraum _zeitraum = Zeitraum.woche;
  bool _pdfLaeuft = false;

  Future<void> _pdfErstellen(BuildContext context) async {
    if (_pdfLaeuft) return;
    setState(() => _pdfLaeuft = true);
    try {
      await pdfFuerBetreuung(context, widget.zustand);
    } finally {
      if (mounted) setState(() => _pdfLaeuft = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.zustand,
      builder: (context, _) {
        final zustand = widget.zustand;
        final daten = zustand.daten;
        final tage = zeitraumTage(
          _zeitraum,
          zustand.abschlussOderHeute,
          zustand.durchgang.start,
        );
        final einstellungen = daten.einstellungen;
        // Energie hat die große Karte, die übrigen kommen klein darunter.
        final kleine = kurvenGroessen(einstellungen).skip(1).toList();

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            children: [
              const Text(
                'Entwicklung',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 14),
              _ZeitraumWahl(
                gewaehlt: _zeitraum,
                onGewaehlt: (z) => setState(() => _zeitraum = z),
              ),
              const SizedBox(height: 14),
              _EnergieKarte(
                werte: reihe(daten, tage, energie),
                tage: tage,
                vergleich: vergleich(
                  daten,
                  _zeitraum,
                  zustand.abschlussOderHeute,
                  energie,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, (groesse, farbe)) in kleine.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: KleineKurvenKarte(
                        groesse: groesse,
                        farbe: farbe,
                        werte: reihe(daten, tage, groesse),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    const Bakti(stimmung: BaktiStimmung.froehlich, breite: 50),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        baktiHinweis(daten, tage),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _pdfErstellen(context),
                icon: const Icon(Icons.download_rounded),
                label: Text(
                  _pdfLaeuft
                      ? 'PDF wird erstellt …'
                      : 'PDF für meine Betreuung',
                ),
                style: hauptKnopf,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ZeitraumWahl extends StatelessWidget {
  const _ZeitraumWahl({required this.gewaehlt, required this.onGewaehlt});

  final Zeitraum gewaehlt;
  final void Function(Zeitraum) onGewaehlt;

  static const _namen = {
    Zeitraum.woche: 'Woche',
    Zeitraum.monat: 'Monat',
    Zeitraum.alles: 'Alles',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          for (final MapEntry(key: z, value: name) in _namen.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: z == gewaehlt,
                child: GestureDetector(
                  onTap: () => onGewaehlt(z),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: z == gewaehlt ? gruen : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: z == gewaehlt
                            ? FontWeight.w900
                            : FontWeight.w800,
                        color: z == gewaehlt ? Colors.white : dunkelgruen,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EnergieKarte extends StatelessWidget {
  const _EnergieKarte({
    required this.werte,
    required this.tage,
    required this.vergleich,
  });

  final List<int?> werte;
  final List<String> tage;
  final String? vergleich;

  /// Beschriftungen unter der Kurve: bei einer Woche jeder Wochentag,
  /// sonst ungefähr fünf Daten.
  List<String> _beschriftungen() {
    if (tage.length <= 7) {
      return [for (final t in tage) _wochentage[datumAusText(t).weekday - 1]];
    }
    final schritt = (tage.length / 4).ceil();
    return [
      for (var i = 0; i < tage.length; i += schritt) _kurzdatum(tage[i]),
      if ((tage.length - 1) % schritt != 0) _kurzdatum(tage.last),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final leer = werte.every((w) => w == null);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Expanded(
                child: Text(
                  'Energie',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                ),
              ),
              if (vergleich case final text?)
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: gruen,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            label: leer
                ? 'Noch keine Einträge zur Energie'
                : 'Kurve der Energie über ${tage.length} Tage',
            child: SizedBox(
              height: 120,
              child: leer
                  ? const Center(
                      child: Text(
                        'Noch keine Einträge',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: gedaempft,
                        ),
                      ),
                    )
                  : CustomPaint(
                      size: Size.infinite,
                      painter: _Kurve(
                        werte: werte,
                        min: energie.min,
                        max: energie.max,
                        farbe: _kurveEnergie,
                        gross: true,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final b in _beschriftungen())
                Text(
                  b,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: gedaempft,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "2026-11-02" → "2.11."
String _kurzdatum(String t) {
  final d = datumAusText(t);
  return '${d.day}.${d.month}.';
}

class KleineKurvenKarte extends StatelessWidget {
  const KleineKurvenKarte({
    super.key,
    required this.groesse,
    required this.farbe,
    required this.werte,
  });

  final Messgroesse groesse;
  final Color farbe;
  final List<int?> werte;

  @override
  Widget build(BuildContext context) {
    final durchschnitt = schnitt(werte);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            groesse.name,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: gedaempft,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            durchschnitt == null ? '–' : groesse.stufeFuer(durchschnitt),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 28,
            width: double.infinity,
            child: CustomPaint(
              painter: _Kurve(
                werte: werte,
                min: groesse.min,
                max: groesse.max,
                farbe: farbe,
                gross: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Zeichnet eine Kurve. Tage ohne Eintrag bleiben als Lücke.
class _Kurve extends CustomPainter {
  _Kurve({
    required this.werte,
    required this.min,
    required this.max,
    required this.farbe,
    required this.gross,
  });

  final List<int?> werte;
  final int min;
  final int max;
  final Color farbe;

  /// Groß: mit Rasterlinien und Punkten, klein: nur die Linie.
  final bool gross;

  @override
  void paint(Canvas canvas, Size size) {
    final rand = gross ? 16.0 : 4.0;
    final breite = size.width - 2 * rand;
    final hoehe = size.height - 2 * rand;
    double y(int wert) => rand + hoehe * (1 - (wert - min) / (max - min));
    double x(int i) => werte.length == 1
        ? size.width / 2
        : rand + breite * i / (werte.length - 1);

    if (gross) {
      final raster = Paint()
        ..color = _rasterLinie
        ..strokeWidth = 2;
      for (var w = min; w <= max; w++) {
        canvas.drawLine(Offset(0, y(w)), Offset(size.width, y(w)), raster);
      }
    }

    final linie = Paint()
      ..color = farbe
      ..style = PaintingStyle.stroke
      ..strokeWidth = gross ? 5 : 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Linie nur zwischen Tagen, die beide einen Eintrag haben.
    final pfad = Path();
    var offen = false;
    for (final (i, w) in werte.indexed) {
      if (w == null) {
        offen = false;
        continue;
      }
      final punkt = Offset(x(i), y(w));
      if (offen) {
        pfad.lineTo(punkt.dx, punkt.dy);
      } else {
        pfad.moveTo(punkt.dx, punkt.dy);
        offen = true;
      }
    }
    canvas.drawPath(pfad, linie);

    // Punkte: groß immer, klein nur bei einzelnen Einträgen ohne Nachbarn.
    final viele = werte.length > 14;
    for (final (i, w) in werte.indexed) {
      if (w == null) continue;
      final allein =
          (i == 0 || werte[i - 1] == null) &&
          (i == werte.length - 1 || werte[i + 1] == null);
      if (!gross && !allein) continue;
      final r = gross ? (viele ? 3.5 : 6.0) : 2.5;
      final mitte = Offset(x(i), y(w));
      canvas.drawCircle(mitte, r, Paint()..color = Colors.white);
      canvas.drawCircle(
        mitte,
        r,
        Paint()
          ..color = gross ? gruen : farbe
          ..style = PaintingStyle.stroke
          ..strokeWidth = gross ? 3 : 2,
      );
    }
  }

  @override
  bool shouldRepaint(_Kurve alt) =>
      alt.werte != werte || alt.farbe != farbe || alt.gross != gross;
}

/// Vor dem Erstellen: Notizen mitnehmen oder nicht (Standard: nicht).
class _PdfFenster extends StatefulWidget {
  const _PdfFenster();

  @override
  State<_PdfFenster> createState() => _PdfFensterState();
}

class _PdfFensterState extends State<_PdfFenster> {
  bool _notizen = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Übersicht als PDF',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Mit deinem Plan, den Kurven und jedem Tag: abgehakte Punkte, '
              'Kalorien und wie es dir ging.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: gedaempft,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Notizen mitnehmen',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              value: _notizen,
              activeThumbColor: Colors.white,
              activeTrackColor: gruen,
              onChanged: (an) => setState(() => _notizen = an),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(context, _notizen),
              style: hauptKnopf,
              child: const Text('PDF erstellen'),
            ),
          ],
        ),
      ),
    );
  }
}
