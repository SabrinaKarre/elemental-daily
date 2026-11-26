// Die Karte „Wie geht es dir?“: Energie, Bauch, Hunger, Schlaf,
// Stuhlgang und Notizen. Alles freiwillig, nochmal antippen hebt die
// Auswahl wieder auf.

import 'package:flutter/material.dart';

import '../daten/modell.dart';
import '../design.dart';
import '../zustand.dart';

/// Die Stufen je Frage: gespeicherter Wert → Beschriftung.
const energieStufen = {1: 'Niedrig', 2: 'Mittel', 3: 'Gut'};
const bauchStufen = {0: 'Keine', 1: 'Leicht', 2: 'Stark'};
const hungerStufen = {0: 'Kein', 1: 'Etwas', 2: 'Stark'};
const schlafStufen = {1: 'Schlecht', 2: 'Okay', 3: 'Gut'};
const stuhlgangArten = {
  'normal': 'Unauffällig',
  'hart': 'Hart',
  'weich': 'Weich',
  'durchfall': 'Durchfall',
  'kein': 'Keiner',
};

class BefindenKarte extends StatelessWidget {
  const BefindenKarte({super.key, required this.zustand, this.datum});

  final AppZustand zustand;

  /// Der Tag, um den es geht. Ohne Angabe heute.
  final String? datum;

  @override
  Widget build(BuildContext context) {
    final tagDatum = datum ?? zustand.heuteDatum;
    final befinden = zustand.tag(tagDatum).befinden;
    final einstellungen = zustand.daten.einstellungen;
    void aendern(void Function(Befinden) a) =>
        zustand.befindenAendern(a, datum: tagDatum);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Wie geht es dir?',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
          ),
          _Frage(
            titel: 'Energie',
            stufen: energieStufen,
            gewaehlt: befinden.energie,
            onGewaehlt: (w) => aendern((b) => b.energie = w),
          ),
          _Frage(
            titel: 'Bauchbeschwerden',
            stufen: bauchStufen,
            gewaehlt: befinden.bauch,
            onGewaehlt: (w) => aendern((b) => b.bauch = w),
          ),
          if (einstellungen.hungerAbfragen)
            _Frage(
              titel: 'Hunger',
              stufen: hungerStufen,
              gewaehlt: befinden.hunger,
              onGewaehlt: (w) => aendern((b) => b.hunger = w),
            ),
          if (einstellungen.schlafAbfragen)
            _Frage(
              titel: 'Schlaf letzte Nacht',
              stufen: schlafStufen,
              gewaehlt: befinden.schlaf,
              onGewaehlt: (w) => aendern((b) => b.schlaf = w),
            ),
          _Frage(
            titel: 'Stuhlgang',
            stufen: stuhlgangArten,
            gewaehlt: befinden.stuhlgang,
            onGewaehlt: (w) => aendern((b) => b.stuhlgang = w),
          ),
          const SizedBox(height: 14),
          _Notizen(
            // Neuer Tag, neues Feld.
            key: ValueKey(tagDatum),
            text: befinden.notizen,
            onGeaendert: (t) => aendern((b) => b.notizen = t),
          ),
        ],
      ),
    );
  }
}

/// Eine Frage mit Auswahl-Knöpfen nebeneinander.
class _Frage<T> extends StatelessWidget {
  const _Frage({
    required this.titel,
    required this.stufen,
    required this.gewaehlt,
    required this.onGewaehlt,
  });

  final String titel;
  final Map<T, String> stufen;
  final T? gewaehlt;

  /// Mit null, wenn die Auswahl aufgehoben wird.
  final void Function(T?) onGewaehlt;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titel,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: gedaempft,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final MapEntry(key: wert, value: text) in stufen.entries)
                ChoiceChip(
                  label: Text(text),
                  selected: gewaehlt == wert,
                  showCheckmark: false,
                  selectedColor: mintHell,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: gewaehlt == wert ? gruen : const Color(0xFFB8DCC9),
                    width: 2,
                  ),
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: gewaehlt == wert
                        ? const Color(0xFF145440)
                        : dunkelgruen,
                  ),
                  onSelected: (_) => onGewaehlt(gewaehlt == wert ? null : wert),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Notizen extends StatefulWidget {
  const _Notizen({super.key, required this.text, required this.onGeaendert});

  final String text;
  final void Function(String) onGeaendert;

  @override
  State<_Notizen> createState() => _NotizenState();
}

class _NotizenState extends State<_Notizen> {
  late final _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _text,
      minLines: 2,
      maxLines: 6,
      textCapitalization: TextCapitalization.sentences,
      decoration: eingabeFeld('Notizen (freiwillig)'),
      onChanged: widget.onGeaendert,
    );
  }
}
