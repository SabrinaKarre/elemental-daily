// Der Einrichtungsassistent beim allerersten Start: Starttag, Grundplan,
// Zutaten. Alles lässt sich später in den Einstellungen ändern.

import 'package:flutter/material.dart';

import '../daten/modell.dart';
import '../design.dart';
import '../einstellungen/einstellungen_seite.dart';
import '../heute/bakti.dart';
import '../heute/bakti_spruch.dart';
import '../zahlen.dart';
import '../zustand.dart';
import '../zutaten_bearbeiten.dart';

class EinrichtungSeite extends StatefulWidget {
  const EinrichtungSeite({super.key, required this.zustand});

  final AppZustand zustand;

  @override
  State<EinrichtungSeite> createState() => _EinrichtungSeiteState();
}

class _EinrichtungSeiteState extends State<EinrichtungSeite> {
  static const _anzahlSeiten = 6;

  int _seite = 0;
  int _heuteIstTag = 1;
  late int _tagesziel = widget.zustand.daten.einstellungen.tagesziel;
  late int _shakes = widget.zustand.daten.einstellungen.shakesProTag;
  late int _testtag = widget.zustand.daten.einstellungen.testtag;
  late Aminosaeuren _aminosaeuren =
      widget.zustand.daten.einstellungen.aminosaeuren;
  late Rezept _rezept = (
    zutaten: widget.zustand.zutaten,
    gramm: widget.zustand.rezeptProShake,
  );

  void _weiter() => setState(() => _seite++);

  void _fertig() => widget.zustand.einrichtungAbschliessen(
    heuteIstTag: _heuteIstTag,
    tagesziel: _tagesziel,
    shakesProTag: _shakes,
    testtag: _testtag,
    zutaten: _rezept.zutaten,
    rezept: _rezept.gramm,
    aminosaeuren: _aminosaeuren,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 22, 0),
              child: Row(
                children: [
                  // Zurück-Knopf, außer auf der ersten Seite.
                  SizedBox(
                    width: 48,
                    child: _seite == 0
                        ? null
                        : IconButton(
                            tooltip: 'Zurück',
                            onPressed: () => setState(() => _seite--),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                  ),
                  const Spacer(),
                  for (var i = 0; i < _anzahlSeiten; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(left: 6),
                      width: i == _seite ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i <= _seite ? gruen : const Color(0xFFB8DCC9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                // Seiten oben ausrichten statt mittig.
                layoutBuilder: (aktuell, vorige) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...vorige, ?aktuell],
                ),
                child: KeyedSubtree(
                  key: ValueKey(_seite),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
                    child: _inhalt(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inhalt() => switch (_seite) {
    0 => _Seite(
      bakti: BaktiStimmung.froehlich,
      titel: 'Hallo, ich bin Bakti!',
      text:
          'Ich begleite dich durch deine Elementardiät. Lass uns kurz '
          'deinen Plan einrichten. Du kannst später alle Einstellungen noch anpassen.',
      knopf: 'Los geht’s',
      onKnopf: _weiter,
    ),
    1 => _Seite(
      titel: 'Welcher Diät-Tag ist heute?',
      text: 'Fängst du heute an, bleib einfach bei Tag 1.',
      knopf: 'Weiter',
      onKnopf: _weiter,
      children: [
        Center(
          child: ZahlStepper(
            text: 'Tag $_heuteIstTag',
            weniger: _heuteIstTag > 1
                ? () => setState(() => _heuteIstTag--)
                : null,
            mehr: _heuteIstTag < 60
                ? () => setState(() => _heuteIstTag++)
                : null,
          ),
        ),
      ],
    ),
    2 => _Seite(
      titel: 'Dein Grundplan',
      text: 'So, wie es mit deiner Betreuung besprochen ist.',
      knopf: 'Weiter',
      onKnopf: _weiter,
      children: [
        _Frage(
          titel: 'Tagesziel',
          child: ZahlStepper(
            text: kcalText(_tagesziel.toDouble()),
            weniger: _tagesziel > 500
                ? () => setState(() => _tagesziel -= 50)
                : null,
            mehr: _tagesziel < 4000
                ? () => setState(() => _tagesziel += 50)
                : null,
          ),
        ),
        _Frage(
          titel: 'Shakes pro Tag',
          child: ZahlAuswahl(
            werte: const [2, 3, 4, 5],
            gewaehlt: _shakes,
            onGewaehlt: (n) => setState(() => _shakes = n),
          ),
        ),
        _Frage(
          titel: 'Welche Aminosäuren nimmst du dazu?',
          child: AminosaeurenAuswahl(
            gewaehlt: _aminosaeuren,
            onGewaehlt: (a) => setState(() => _aminosaeuren = a),
          ),
        ),
        _Frage(
          titel: 'An welchem Tag ist dein Test?',
          child: ZahlStepper(
            text: 'Tag $_testtag',
            weniger: _testtag > 2 ? () => setState(() => _testtag--) : null,
            mehr: _testtag < 60 ? () => setState(() => _testtag++) : null,
          ),
        ),
      ],
    ),
    3 => _Seite(
      titel: 'Deine Zutaten',
      children: [
        ZutatenEingabe(
          zutaten: _rezept.zutaten,
          gramm: _rezept.gramm,
          tagesziel: _tagesziel,
          shakesProTag: _shakes,
          vorschlag: grundrezeptVorschlag(_aminosaeuren),
          knopfText: 'Weiter',
          ueberschrift: false,
          onFertig: (rezept) => setState(() {
            _rezept = rezept;
            _seite++;
          }),
        ),
        Center(
          child: TextButton(
            onPressed: _weiter,
            style: TextButton.styleFrom(foregroundColor: gedaempft),
            child: const Text('Später in den Einstellungen'),
          ),
        ),
      ],
    ),
    4 => _Seite(
      bakti: BaktiStimmung.froehlich,
      titel: 'Soll ich dich erinnern?',
      text:
          'Ich schicke dir gern eine sanfte Erinnerung, wenn ein Shake oder '
          'Binder dran ist, auch wenn die App zu ist. Nachts von 23 bis '
          '7 Uhr bleibt es ruhig. Dafür fragt dein Handy gleich einmal um '
          'Erlaubnis.',
      children: [
        FilledButton(
          onPressed: () async {
            // Wird abgelehnt, geht es trotzdem ganz normal weiter.
            await widget.zustand.benachrichtigungen?.erlauben();
            _weiter();
          },
          style: hauptKnopf,
          child: const Text('Ja, gern'),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: _weiter,
            style: TextButton.styleFrom(foregroundColor: gedaempft),
            child: const Text('Lieber nicht'),
          ),
        ),
      ],
    ),
    _ => _Seite(
      bakti: BaktiStimmung.feiert,
      titel: 'Alles bereit!',
      text:
          'Heute ist Tag $_heuteIstTag. Deinen Tagesplan mit Uhrzeiten, '
          'Binder & Co. kannst du in der Heute-Ansicht anpassen: einfach '
          'eine Zeile antippen oder ein Plus zum Einfügen.',
      knopf: 'Zu meinem Tag',
      onKnopf: _fertig,
    ),
  };
}

/// Eine Seite im Assistenten: optional Bakti, Titel, Text, Inhalt, Knopf.
class _Seite extends StatelessWidget {
  const _Seite({
    this.bakti,
    required this.titel,
    this.text,
    this.knopf,
    this.onKnopf,
    this.children = const [],
  });

  final BaktiStimmung? bakti;
  final String titel;
  final String? text;
  final String? knopf;
  final VoidCallback? onKnopf;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bakti case final stimmung?) ...[
          const SizedBox(height: 24),
          Center(child: Bakti(stimmung: stimmung, breite: 140)),
          const SizedBox(height: 24),
        ],
        Text(
          titel,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        if (text case final text?) ...[
          const SizedBox(height: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: gedaempft,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 24),
        ...children,
        if (knopf case final knopf?) ...[
          const SizedBox(height: 24),
          FilledButton(
            onPressed: onKnopf,
            style: hauptKnopf,
            child: Text(knopf),
          ),
        ],
      ],
    );
  }
}

class _Frage extends StatelessWidget {
  const _Frage({required this.titel, required this.child});

  final String titel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titel,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Center(child: child),
        ],
      ),
    );
  }
}
