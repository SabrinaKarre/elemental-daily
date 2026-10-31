// Die Übersicht als PDF, z. B. für die Betreuung: Durchgang, Plan,
// Kurven und eine Tabelle mit einer Zeile pro Tag. Entstanden auf dem
// Handy, nichts geht ins Internet.
//
// Entschieden mit Sabrina am 31.10.2026: Kalorien pro Tag kommen mit
// hinein, Notizen nur, wenn sie es beim Erstellen einschaltet.

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../daten/modell.dart';
import '../heute/befinden_karte.dart';
import '../zahlen.dart';
import 'auswertung.dart';

const _gruen = PdfColor.fromInt(0xFF1F7A5C);
const _dunkel = PdfColor.fromInt(0xFF17392E);
const _gedaempft = PdfColor.fromInt(0xFF4C7466);
const _mintHell = PdfColor.fromInt(0xFFDDF2E6);
const _raster = PdfColor.fromInt(0xFFDDE8E2);

/// "2026-11-02" → "2.11.2026"
String _datum(String t) {
  final d = datumAusText(t);
  return '${d.day}.${d.month}.${d.year}';
}

/// Kalorien der abgehakten Shakes eines Tages, null wenn keiner abgehakt ist.
double? kalorienAbgehakt(TagEintrag tag, List<Zutat> zutaten) {
  final shakes = tag.plan.where(
    (e) => e.art == EintragArt.shake && tag.erledigt.contains(e.id),
  );
  if (shakes.isEmpty || zutaten.isEmpty) return null;
  return shakes.fold<double>(
    0,
    (summe, s) => summe + kalorien(tag.mengenFuer(s), zutaten),
  );
}

/// Erstellt die PDF für den laufenden Durchgang bis [heute].
Future<Uint8List> uebersichtPdf({
  required AppDaten daten,
  required Durchgang durchgang,
  required String heute,
  required bool mitNotizen,
}) {
  final e = daten.einstellungen;
  final tage = zeitraumTage(Zeitraum.alles, heute, durchgang.start);
  final geschafft = tage
      .where((t) => daten.tage[t]?.abgeschlossen ?? false)
      .length;
  final rezept =
      daten.vorlage
          .where((x) => x.art == EintragArt.shake)
          .firstOrNull
          ?.mengen ??
      const {};

  final groessen = [
    (energie, const PdfColor.fromInt(0xFF3FAE7E)),
    (bauch, const PdfColor.fromInt(0xFF9A7BD6)),
    if (e.hungerAbfragen) (hunger, const PdfColor.fromInt(0xFFE5B400)),
    if (e.schlafAbfragen) (schlaf, const PdfColor.fromInt(0xFF5B8DEF)),
  ];

  final doc = pw.Document(
    title: 'Elemental Daily – Übersicht',
    // Helvetica ist in jedem PDF-Programm eingebaut und kann Umlaute.
    // Nunito geht hier nicht: Das pdf-Paket kennt von der variablen
    // Schriftdatei nur die dünnste Stärke.
    theme: pw.ThemeData.withFont(
      base: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
    ),
  );
  const klein = pw.TextStyle(fontSize: 9, color: _gedaempft);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Elemental Daily · erstellt am ${_datum(heute)} · '
            'Diese Übersicht ersetzt keine medizinische Beratung.',
            style: klein,
          ),
          pw.Text(
            'Seite ${context.pageNumber} von ${context.pagesCount}',
            style: klein,
          ),
        ],
      ),
      build: (context) => [
        pw.Text(
          'Elemental Daily – Übersicht',
          style: const pw.TextStyle(fontSize: 22, color: _dunkel),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          'Durchgang seit ${_datum(durchgang.start)} · '
          'Stand Tag ${durchgang.tagNummer(heute)} · '
          'Testtag: Tag ${e.testtag} · '
          '$geschafft ${geschafft == 1 ? 'Tag' : 'Tage'} geschafft',
          style: const pw.TextStyle(fontSize: 11, color: _gedaempft),
        ),
        pw.SizedBox(height: 14),
        _abschnitt('Plan'),
        pw.Text(
          'Tagesziel ${kcalText(e.tagesziel.toDouble())} · '
          '${e.shakesProTag} Shakes pro Tag',
          style: const pw.TextStyle(fontSize: 10),
        ),
        if (e.zutaten.isNotEmpty)
          pw.Text(
            'Pro Shake: ${[for (final z in e.zutaten) '${z.name} ${zahlText(rezept[z.id] ?? 0)} g '
                  '(${zahlText(z.kcalPro100g)} kcal/100 g)'].join(', ')}',
            style: const pw.TextStyle(fontSize: 10),
          ),
        pw.SizedBox(height: 14),
        _abschnitt('Verlauf'),
        pw.Wrap(
          spacing: 16,
          runSpacing: 10,
          children: [
            for (final (g, farbe) in groessen)
              _kurve(g, farbe, reihe(daten, tage, g)),
          ],
        ),
        pw.SizedBox(height: 14),
        _abschnitt('Tag für Tag'),
        pw.TableHelper.fromTextArray(
          headerStyle: const pw.TextStyle(fontSize: 8, color: PdfColors.white),
          headerDecoration: const pw.BoxDecoration(color: _gruen),
          cellStyle: const pw.TextStyle(fontSize: 8),
          oddRowDecoration: const pw.BoxDecoration(color: _mintHell),
          cellAlignment: pw.Alignment.centerLeft,
          headers: [
            'Datum',
            'Tag',
            'Erledigt',
            'kcal',
            'Energie',
            'Bauch',
            if (e.hungerAbfragen) 'Hunger',
            if (e.schlafAbfragen) 'Schlaf',
            'Stuhlgang',
            if (mitNotizen) 'Notizen',
          ],
          data: [for (final t in tage) _zeile(daten, durchgang, t, mitNotizen)],
        ),
      ],
    ),
  );
  return doc.save();
}

pw.Widget _abschnitt(String titel) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 6),
  child: pw.Text(titel, style: const pw.TextStyle(fontSize: 14, color: _gruen)),
);

List<String> _zeile(
  AppDaten daten,
  Durchgang durchgang,
  String t,
  bool mitNotizen,
) {
  final e = daten.einstellungen;
  final tag = daten.tage[t];
  final b = tag?.befinden;
  String stufe(Messgroesse g) {
    final w = b == null ? null : g.wert(b);
    return w == null ? '–' : g.stufen[w] ?? '–';
  }

  final kcal = tag == null ? null : kalorienAbgehakt(tag, e.zutaten);
  return [
    _datum(t),
    '${durchgang.tagNummer(t)}',
    tag == null
        ? '–'
        : '${tag.plan.where((x) => tag.erledigt.contains(x.id)).length}/${tag.plan.length}'
              '${tag.abgeschlossen ? ' geschafft' : ''}',
    kcal == null ? '–' : kcalText(kcal).replaceAll(' kcal', ''),
    stufe(energie),
    stufe(bauch),
    if (e.hungerAbfragen) stufe(hunger),
    if (e.schlafAbfragen) stufe(schlaf),
    stuhlgangArten[b?.stuhlgang] ?? '–',
    if (mitNotizen) b?.notizen ?? '',
  ];
}

/// Eine kleine Kurve mit Titel. Tage ohne Eintrag bleiben als Lücke.
pw.Widget _kurve(Messgroesse g, PdfColor farbe, List<int?> werte) {
  const breite = 240.0;
  const hoehe = 56.0;
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        '${g.name} (unten ${g.stufen[g.min]}, oben ${g.stufen[g.max]})',
        style: const pw.TextStyle(fontSize: 9, color: _gedaempft),
      ),
      pw.SizedBox(height: 3),
      pw.CustomPaint(
        size: const PdfPoint(breite, hoehe),
        painter: (canvas, size) {
          const rand = 5.0;
          // In PDFs liegt der Nullpunkt unten links.
          double y(int w) =>
              rand + (size.y - 2 * rand) * (w - g.min) / (g.max - g.min);
          double x(int i) => werte.length == 1
              ? size.x / 2
              : rand + (size.x - 2 * rand) * i / (werte.length - 1);

          canvas
            ..setStrokeColor(_raster)
            ..setLineWidth(0.6);
          for (var w = g.min; w <= g.max; w++) {
            canvas
              ..moveTo(0, y(w))
              ..lineTo(size.x, y(w));
          }
          canvas.strokePath();

          canvas
            ..setStrokeColor(farbe)
            ..setFillColor(farbe)
            ..setLineWidth(1.8)
            ..setLineCap(PdfLineCap.round)
            ..setLineJoin(PdfLineJoin.round);
          var offen = false;
          for (final (i, w) in werte.indexed) {
            if (w == null) {
              offen = false;
              continue;
            }
            if (offen) {
              canvas.lineTo(x(i), y(w));
            } else {
              canvas.moveTo(x(i), y(w));
              offen = true;
            }
          }
          canvas.strokePath();
          for (final (i, w) in werte.indexed) {
            if (w == null) continue;
            canvas.drawEllipse(x(i), y(w), 1.8, 1.8);
          }
          canvas.fillPath();
        },
      ),
    ],
  );
}
