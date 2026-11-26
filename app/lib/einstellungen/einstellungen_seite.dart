// Die Einstellungen nach dem Entwurf Minz-Einstellungen.

import 'package:flutter/material.dart';

import '../daten/modell.dart';
import '../design.dart';
import '../erinnerungen/benachrichtigungen.dart';
import '../heute/eintrag_bearbeiten.dart';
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
      vorschlag: grundrezeptVorschlag(e.aminosaeuren),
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
                  const SizedBox(height: 12),
                  const Text(
                    'Aminosäuren',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  AminosaeurenAuswahl(
                    gewaehlt: e.aminosaeuren,
                    onGewaehlt: (a) =>
                        zustand.einstellungenAendern(aminosaeuren: a),
                  ),
                  if (e.aminosaeuren == Aminosaeuren.presslinge)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Jeder Shake zeigt „+ ${presslingeProShake(e)} '
                        'EAA-Presslinge“, passend zum Tagesziel.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: gedaempft,
                        ),
                      ),
                    ),
                  if (e.aminosaeuren == Aminosaeuren.smap)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'SMAP gehört als Zutat ins Rezept (unten bei „Meine '
                        'Zutaten“).',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: gedaempft,
                        ),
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
              _ErinnerungsKarte(zustand: zustand),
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

/// Hauptschalter, Ruhezeit und Hinweise zur Erlaubnis.
class _ErinnerungsKarte extends StatefulWidget {
  const _ErinnerungsKarte({required this.zustand});

  final AppZustand zustand;

  @override
  State<_ErinnerungsKarte> createState() => _ErinnerungsKarteState();
}

class _ErinnerungsKarteState extends State<_ErinnerungsKarte>
    with WidgetsBindingObserver {
  /// null, solange noch nicht nachgesehen wurde.
  bool? _erlaubt;
  bool? _puenktlich;

  Benachrichtigungen? get _b => widget.zustand.benachrichtigungen;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _nachsehen();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Zurück aus den Handy-Einstellungen: nachsehen, was jetzt erlaubt ist.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _nachsehen();
  }

  Future<void> _nachsehen() async {
    final b = _b;
    if (b == null) return;
    final erlaubt = await b.erlaubt();
    final puenktlich = await b.puenktlichErlaubt();
    if (!mounted) return;
    setState(() {
      _erlaubt = erlaubt;
      _puenktlich = puenktlich;
    });
  }

  Future<void> _erlauben() async {
    final b = _b!;
    // Hat man schon einmal abgelehnt, fragt Android nicht mehr selbst.
    // Dann geht es direkt zur passenden Seite in den Handy-Einstellungen.
    if (!await b.erlauben()) await b.einstellungenOeffnen();
    await _nachsehen();
    widget.zustand.benachrichtigungen?.neuPlanen(widget.zustand.daten);
  }

  Future<void> _ruhezeit({required bool anfang}) async {
    final e = widget.zustand.daten.einstellungen;
    final minuten = await uhrzeitWaehlen(
      context,
      anfang ? e.ruheVon : e.ruheBis,
    );
    if (minuten == null) return;
    widget.zustand.einstellungenAendern(
      ruheVon: anfang ? minuten : null,
      ruheBis: anfang ? null : minuten,
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.zustand.daten.einstellungen;
    return _Karte(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const _Symbol(Icons.notifications_active_outlined),
          title: const Text(
            'Erinnerungen',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          subtitle: const Text(
            'Welche Zeile erinnert, stellst du beim Bearbeiten der Zeile ein.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: gedaempft,
            ),
          ),
          value: e.erinnerungenAn,
          activeThumbColor: Colors.white,
          activeTrackColor: gruen,
          onChanged: (an) =>
              widget.zustand.einstellungenAendern(erinnerungenAn: an),
        ),
        if (e.erinnerungenAn) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Ruhezeit',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            value: e.ruhezeitAn,
            activeThumbColor: Colors.white,
            activeTrackColor: gruen,
            onChanged: (an) =>
                widget.zustand.einstellungenAendern(ruhezeitAn: an),
          ),
          if (e.ruhezeitAn) ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Von',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
                _Uhrzeit(
                  text: _uhrzeit(e.ruheVon),
                  label: 'Ruhezeit beginnt',
                  onTap: () => _ruhezeit(anfang: true),
                ),
                const Text(
                  ' bis ',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                _Uhrzeit(
                  text: _uhrzeit(e.ruheBis),
                  label: 'Ruhezeit endet',
                  onTap: () => _ruhezeit(anfang: false),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text(
                'In dieser Zeit kommen keine Erinnerungen.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: gedaempft,
                ),
              ),
            ),
          ],
          if (_erlaubt == false)
            _Hinweis(
              text:
                  'Benachrichtigungen sind für Elemental Daily noch aus. '
                  'Damit Bakti dich erinnern kann, tippe auf den Knopf. '
                  'Öffnen sich die Handy-Einstellungen, schalte dort '
                  '„Benachrichtigungen“ ein und komm einfach zurück.',
              knopf: 'Benachrichtigungen erlauben',
              onKnopf: _erlauben,
            )
          else if (_erlaubt == true && _puenktlich == false)
            _Hinweis(
              text:
                  'Erinnerungen können ein paar Minuten später kommen. '
                  'Für Erinnerungen auf die Minute: Knopf antippen, '
                  '„Wecker und Erinnerungen“ erlauben und zurückkommen.',
              knopf: 'Pünktlich erinnern',
              onKnopf: () async {
                await _b!.puenktlichErlauben();
                await _nachsehen();
              },
            ),
        ],
      ],
    );
  }
}

/// 23:00 aus Minuten seit Mitternacht.
String _uhrzeit(int minuten) =>
    '${(minuten ~/ 60).toString().padLeft(2, '0')}:'
    '${(minuten % 60).toString().padLeft(2, '0')}';

class _Uhrzeit extends StatelessWidget {
  const _Uhrzeit({
    required this.text,
    required this.label,
    required this.onTap,
  });

  final String text;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label, $text',
      excludeSemantics: true,
      child: Material(
        color: mintHell,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sanfter blauer Hinweis mit Knopf.
class _Hinweis extends StatelessWidget {
  const _Hinweis({
    required this.text,
    required this.knopf,
    required this.onKnopf,
  });

  final String text;
  final String knopf;
  final VoidCallback onKnopf;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: infoBlau,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: infoBlauText,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: onKnopf,
            style: FilledButton.styleFrom(
              backgroundColor: infoBlauText,
              foregroundColor: Colors.white,
              textStyle: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            child: Text(knopf),
          ),
        ],
      ),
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

/// Presslinge, SMAP-Pulver oder keine (auch im Einrichtungsassistenten).
class AminosaeurenAuswahl extends StatelessWidget {
  const AminosaeurenAuswahl({
    super.key,
    required this.gewaehlt,
    required this.onGewaehlt,
  });

  final Aminosaeuren gewaehlt;
  final void Function(Aminosaeuren) onGewaehlt;

  static const _namen = {
    Aminosaeuren.presslinge: 'EAA-Presslinge',
    Aminosaeuren.smap: 'SMAP-Pulver',
    Aminosaeuren.keine: 'Keine',
  };

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final MapEntry(key: art, value: name) in _namen.entries)
          ChoiceChip(
            label: Text(name),
            selected: gewaehlt == art,
            showCheckmark: false,
            selectedColor: gruen,
            backgroundColor: const Color(0xFFEEF5F1),
            side: BorderSide.none,
            labelStyle: TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w900,
              color: gewaehlt == art ? Colors.white : dunkelgruen,
            ),
            onSelected: (_) => onGewaehlt(art),
          ),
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
