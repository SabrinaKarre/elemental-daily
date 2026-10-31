// Die Einstellungen nach dem Entwurf Minz-Einstellungen.

import 'package:flutter/material.dart';

import '../design.dart';
import '../zahlen.dart';
import '../zustand.dart';
import '../zutaten_bearbeiten.dart';

class EinstellungenSeite extends StatelessWidget {
  const EinstellungenSeite({super.key, required this.zustand});

  final AppZustand zustand;

  /// Meldet unten kurz, ab wann ein geänderter Plan gilt.
  void _planGeaendert(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            zustand.heuteBegonnen
                ? 'Shakes und Mengen neu berechnet. Gilt ab morgen, '
                      'weil du heute schon angefangen hast.'
                : 'Shakes und Mengen neu berechnet. Gilt schon ab heute.',
          ),
        ),
      );
  }

  Future<void> _zutaten(BuildContext context) async {
    final e = zustand.daten.einstellungen;
    final rezept = await zutatenBearbeiten(
      context,
      zutaten: zustand.zutaten,
      gramm: zustand.rezeptProShake,
      tagesziel: e.tagesziel,
      shakesProTag: e.shakesProTag,
    );
    if (rezept == null) return;
    zustand.rezeptSpeichern(rezept.zutaten, rezept.gramm);
    if (context.mounted) _planGeaendert(context);
  }

  Future<void> _neuerDurchgang(BuildContext context) async {
    final ja = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Neuen Durchgang starten?'),
        content: const Text(
          'Heute wird wieder Tag 1. Deine bisherigen Tage bleiben im '
          'Kalender und in der Entwicklung erhalten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: koralle,
              foregroundColor: koralleText,
            ),
            child: const Text('Starten'),
          ),
        ],
      ),
    );
    if (ja == true) zustand.neuenDurchgangStarten();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: zustand,
      builder: (context, _) {
        final e = zustand.daten.einstellungen;
        final rezept = zustand.rezeptProShake;
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            children: [
              const Text(
                'Einstellungen',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              _Karte(
                children: [
                  _Zeile(
                    titel: 'Tagesziel',
                    rechts: ZahlStepper(
                      text: kcalText(e.tagesziel.toDouble()),
                      weniger: e.tagesziel > 500
                          ? () {
                              zustand.einstellungenAendern(
                                tagesziel: e.tagesziel - 50,
                              );
                              _planGeaendert(context);
                            }
                          : null,
                      mehr: e.tagesziel < 4000
                          ? () {
                              zustand.einstellungenAendern(
                                tagesziel: e.tagesziel + 50,
                              );
                              _planGeaendert(context);
                            }
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Zeile(
                    titel: 'Shakes pro Tag',
                    rechts: ZahlAuswahl(
                      werte: const [2, 3, 4, 5],
                      gewaehlt: e.shakesProTag,
                      onGewaehlt: (n) {
                        zustand.einstellungenAendern(shakesProTag: n);
                        _planGeaendert(context);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Zeile(
                    titel: 'Testtag',
                    rechts: ZahlStepper(
                      text: 'Tag ${e.testtag}',
                      weniger: e.testtag > 2
                          ? () => zustand.einstellungenAendern(
                              testtag: e.testtag - 1,
                            )
                          : null,
                      mehr: e.testtag < 60
                          ? () => zustand.einstellungenAendern(
                              testtag: e.testtag + 1,
                            )
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Karte(
                children: [
                  // Wrap statt Row: Bei großer Schrift rutscht der Hinweis
                  // in die nächste Zeile.
                  const Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 8,
                    children: [
                      Text(
                        'Meine Zutaten',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'kcal je 100 g · pro Shake',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: gedaempft,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final z in zustand.zutaten)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2FAF5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              z.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text.rich(
                            TextSpan(
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                              children: [
                                TextSpan(
                                  text: zahlText(z.kcalPro100g),
                                  style: const TextStyle(color: gedaempft),
                                ),
                                const TextSpan(text: ' · '),
                                TextSpan(
                                  text: '${zahlText(rezept[z.id] ?? 0)} g',
                                  style: const TextStyle(color: gruen),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  OutlinedButton(
                    onPressed: () => _zutaten(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: gruen,
                      minimumSize: const Size.fromHeight(44),
                      side: const BorderSide(
                        color: Color(0xFF9ED9BA),
                        width: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: Text(
                      zustand.zutaten.isEmpty
                          ? '+ Zutaten anlegen'
                          : 'Zutaten bearbeiten',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Karte(
                children: [
                  const Text(
                    'Bei „Wie geht es dir?“ fragen',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  _Schalter(
                    titel: 'Hunger',
                    an: e.hungerAbfragen,
                    onGeaendert: (an) =>
                        zustand.einstellungenAendern(hungerAbfragen: an),
                  ),
                  _Schalter(
                    titel: 'Schlaf',
                    an: e.schlafAbfragen,
                    onGeaendert: (an) =>
                        zustand.einstellungenAendern(schlafAbfragen: an),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _Karte(
                children: [
                  Row(
                    children: [
                      _Symbol(Icons.verified_user_outlined),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sicherung ist an',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Automatisch über dein Google-Konto. So '
                              'kommen deine Daten auch auf ein neues Handy mit.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: gedaempft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Karte(
                children: [
                  Row(
                    children: [
                      const _Symbol(Icons.restart_alt_rounded),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Durchgang seit ${_datum(zustand.durchgang.start)}, '
                          'heute Tag ${zustand.heuteTagNummer}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => _neuerDurchgang(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: gedaempft,
                      minimumSize: const Size.fromHeight(44),
                      side: const BorderSide(
                        color: Color(0xFFB8DCC9),
                        width: 2,
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: const Text('Neuen Durchgang starten'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "2026-11-02" → "2.11.2026"
String _datum(String text) {
  final [jahr, monat, tag] = text.split('-').map(int.parse).toList();
  return '$tag.$monat.$jahr';
}

class _Karte extends StatelessWidget {
  const _Karte({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Material statt Container: Schalter und Knöpfe darin brauchen es,
    // um ihre Tipp-Wellen zu zeichnen.
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _Zeile extends StatelessWidget {
  const _Zeile({required this.titel, required this.rechts});

  final String titel;
  final Widget rechts;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            titel,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        rechts,
      ],
    );
  }
}

class _Symbol extends StatelessWidget {
  const _Symbol(this.symbol);

  final IconData symbol;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: mintHell,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(symbol, size: 20, color: const Color(0xFF145440)),
    );
  }
}

/// − Wert + mit runden Knöpfen (auch im Einrichtungsassistenten).
class ZahlStepper extends StatelessWidget {
  const ZahlStepper({super.key, required this.text, this.weniger, this.mehr});

  final String text;
  final VoidCallback? weniger;
  final VoidCallback? mehr;

  @override
  Widget build(BuildContext context) {
    Widget knopf(String zeichen, String label, VoidCallback? onTap) =>
        Semantics(
          button: true,
          label: label,
          child: IconButton.filled(
            onPressed: onTap,
            style: IconButton.styleFrom(
              backgroundColor: mintHell,
              foregroundColor: const Color(0xFF145440),
              fixedSize: const Size(36, 36),
              minimumSize: const Size(36, 36),
            ),
            icon: Text(
              zeichen,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        knopf('−', 'Weniger', weniger),
        SizedBox(
          width: 96,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
        ),
        knopf('+', 'Mehr', mehr),
      ],
    );
  }
}

/// Auswahl wie 2 | 3 | 4 in einer hellen Pille.
class ZahlAuswahl extends StatelessWidget {
  const ZahlAuswahl({
    super.key,
    required this.werte,
    required this.gewaehlt,
    required this.onGewaehlt,
  });

  final List<int> werte;
  final int gewaehlt;
  final void Function(int) onGewaehlt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF5F1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final w in werte)
            Semantics(
              button: true,
              selected: w == gewaehlt,
              label: '$w Shakes',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: w == gewaehlt ? null : () => onGewaehlt(w),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: w == gewaehlt ? gruen : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '$w',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: w == gewaehlt ? Colors.white : dunkelgruen,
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

class _Schalter extends StatelessWidget {
  const _Schalter({
    required this.titel,
    required this.an,
    required this.onGeaendert,
  });

  final String titel;
  final bool an;
  final void Function(bool) onGeaendert;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        titel,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
      ),
      value: an,
      activeThumbColor: Colors.white,
      activeTrackColor: gruen,
      onChanged: onGeaendert,
    );
  }
}
