// Das Ende der Diät (siehe BAUPLAN.md, Abschnitt „Ende der Diät“):
// das Fenster zum Abschließen, Baktis große Feier mit Konfetti und die
// Abschlusskarte mit Bilanz, die danach statt der Tagesansicht erscheint.

import 'dart:math';

import 'package:flutter/material.dart';

import '../daten/modell.dart';
import '../design.dart';
import '../entwicklung/auswertung.dart';
import '../entwicklung/entwicklung_seite.dart';
import '../heute/bakti.dart';
import '../heute/bakti_spruch.dart';
import '../zustand.dart';

/// Fragt nach dem Testergebnis (freiwillig) und schließt die Diät ab.
Future<void> diaetAbschliessenFragen(
  BuildContext context,
  AppZustand zustand,
) async {
  final notiz = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const _AbschlussFenster(),
  );
  if (notiz != null) zustand.diaetAbschliessen(notiz);
}

class _AbschlussFenster extends StatefulWidget {
  const _AbschlussFenster();

  @override
  State<_AbschlussFenster> createState() => _AbschlussFensterState();
}

class _AbschlussFensterState extends State<_AbschlussFenster> {
  final _notiz = TextEditingController();

  @override
  void dispose() {
    _notiz.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Diät abschließen',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'Hier kannst du dir das Ergebnis notieren, wenn du magst. '
                'Danach bleibt alles im Kalender und in der Entwicklung '
                'nachlesbar.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: gedaempft,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _notiz,
                minLines: 2,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: eingabeFeld('Testergebnis (freiwillig)'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(context, _notiz.text),
                style: hauptKnopf,
                child: const Text('Diät abschließen'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(foregroundColor: gedaempft),
                  child: const Text('Abbrechen'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Erscheint nach dem Abschließen statt der Tagesansicht.
class AbschlussSeite extends StatefulWidget {
  const AbschlussSeite({super.key, required this.zustand});

  final AppZustand zustand;

  @override
  State<AbschlussSeite> createState() => _AbschlussSeiteState();
}

class _AbschlussSeiteState extends State<AbschlussSeite> {
  // Gefeiert wird nur am Abschlusstag selbst, nicht bei jedem Öffnen.
  late final bool _feiern =
      widget.zustand.durchgang.abgeschlossenAm == widget.zustand.heuteDatum;
  int _hopfer = 0;

  @override
  void initState() {
    super.initState();
    if (_feiern) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => mounted ? setState(() => _hopfer++) : null,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final zustand = widget.zustand;
    final d = zustand.durchgang;
    final ende = zustand.abschlussOderHeute;
    final tage = zeitraumTage(Zeitraum.alles, ende, d.start);
    final geschafft = zustand.abgeschlosseneTage;

    return Stack(
      children: [
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            children: [
              Center(
                child: Bakti(
                  stimmung: BaktiStimmung.feiert,
                  hopfer: _hopfer,
                  breite: 130,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Du hast es wirklich durchgezogen. Ich bin so stolz auf dich!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 18),
              _Karte(
                children: [
                  Text(
                    '${_datum(d.start)} bis ${_datum(ende)} · '
                    '${tage.length} ${tage.length == 1 ? 'Tag' : 'Tage'}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: gedaempft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$geschafft ${geschafft == 1 ? 'Tag' : 'Tage'} geschafft',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (geschafft > 0) ...[
                    const SizedBox(height: 8),
                    Semantics(
                      label: '$geschafft Sternchen',
                      excludeSemantics: true,
                      child: Wrap(
                        spacing: 2,
                        runSpacing: 2,
                        children: [
                          for (var i = 0; i < geschafft; i++)
                            const Icon(
                              Icons.star_rounded,
                              size: 22,
                              color: gelb,
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (d.ergebnisNotiz.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Deine Notiz zum Ergebnis',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: gedaempft,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      d.ergebnisNotiz,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Deine Entwicklung auf einen Blick',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.45,
                children: [
                  for (final (g, farbe) in kurvenGroessen(
                    zustand.daten.einstellungen,
                  ))
                    KleineKurvenKarte(
                      groesse: g,
                      farbe: farbe,
                      werte: reihe(zustand.daten, tage, g),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => pdfFuerBetreuung(context, zustand),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Übersicht als PDF'),
                style: hauptKnopf,
              ),
              const SizedBox(height: 10),
              const Text(
                'Einen neuen Durchgang startest du in den Einstellungen.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: gedaempft,
                ),
              ),
            ],
          ),
        ),
        if (_feiern) const Positioned.fill(child: Konfetti()),
      ],
    );
  }
}

/// "2026-11-02" → "2.11.2026"
String _datum(String t) {
  final d = datumAusText(t);
  return '${d.day}.${d.month}.${d.year}';
}

class _Karte extends StatelessWidget {
  const _Karte({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

/// Einmal herabrieselndes Konfetti in den App-Farben.
class Konfetti extends StatefulWidget {
  const Konfetti({super.key});

  @override
  State<Konfetti> createState() => _KonfettiState();
}

class _KonfettiState extends State<Konfetti>
    with SingleTickerProviderStateMixin {
  late final _lauf = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..forward();

  // Feste Startwerte, damit jedes Stück seinen eigenen Weg fällt.
  final _stuecke = List.generate(60, (i) {
    final z = Random(i);
    return (
      x: z.nextDouble(),
      verzoegerung: z.nextDouble() * 0.35,
      drehung: z.nextDouble() * pi * 4,
      farbe: const [koralle, gelb, baktiMint, gruen][i % 4],
      breite: 6 + z.nextDouble() * 6,
    );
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
        builder: (context, _) => _lauf.isCompleted
            ? const SizedBox.shrink()
            : CustomPaint(painter: _KonfettiMaler(_lauf.value, _stuecke)),
      ),
    );
  }
}

class _KonfettiMaler extends CustomPainter {
  _KonfettiMaler(this.t, this.stuecke);

  final double t;
  final List<
    ({
      double x,
      double verzoegerung,
      double drehung,
      Color farbe,
      double breite,
    })
  >
  stuecke;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in stuecke) {
      final f = ((t - s.verzoegerung) / (1 - s.verzoegerung)).clamp(0.0, 1.0);
      if (f <= 0) continue;
      final y = -20 + (size.height + 40) * f;
      final x = s.x * size.width + sin(f * pi * 3 + s.drehung) * 18;
      final deckkraft = f > 0.85 ? (1 - f) / 0.15 : 1.0;
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(s.drehung * f);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: s.breite,
          height: s.breite * 0.5,
        ),
        Paint()..color = s.farbe.withValues(alpha: deckkraft),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_KonfettiMaler alt) => alt.t != t;
}
