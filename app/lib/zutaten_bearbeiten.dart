// Fenster für die Zutaten: Produktname und kcal pro 100 g vom Etikett,
// dazu die Gramm pro Shake (das Rezept). Wird in der Heute-Ansicht, in den
// Einstellungen und im Einrichtungsassistenten benutzt.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'daten/modell.dart';
import 'daten/planung.dart';
import 'design.dart';
import 'zahlen.dart';

typedef Rezept = ({List<Zutat> zutaten, Map<String, double> gramm});

/// Öffnet das Fenster. Gibt Zutaten und Rezept zurück, bei Abbruch null.
Future<Rezept?> zutatenBearbeiten(
  BuildContext context, {
  required List<Zutat> zutaten,
  required Map<String, double> gramm,
  required int tagesziel,
  required int shakesProTag,
  List<ZutatVorschlag> vorschlag = const [],
}) => showModalBottomSheet<Rezept>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
        child: Builder(
          builder: (context) => ZutatenEingabe(
            zutaten: zutaten,
            gramm: gramm,
            tagesziel: tagesziel,
            shakesProTag: shakesProTag,
            vorschlag: vorschlag,
            knopfText: 'Speichern',
            onFertig: (rezept) => Navigator.pop(context, rezept),
            onAbbrechen: () => Navigator.pop(context),
          ),
        ),
      ),
    ),
  ),
);

/// Vorschlag für eine Zutat ohne kcal: Die stehen auf dem Etikett und
/// werden von der Nutzerin eingetragen.
typedef ZutatVorschlag = ({String name, double? gramm});

/// Das Grundrezept als Vorschlag, mit SMAP als vierter Zutat, falls
/// SMAP-Pulver genommen wird (Menge vom Etikett oder der Betreuung).
List<ZutatVorschlag> grundrezeptVorschlag(Aminosaeuren aminosaeuren) => [
  for (final z in grundrezept) (name: z.name, gramm: z.gramm),
  if (aminosaeuren == Aminosaeuren.smap) (name: 'SMAP', gramm: null),
];

/// Eine Zeile, solange noch getippt wird.
class _Zeile {
  _Zeile.vorschlag(ZutatVorschlag v)
    : id = null,
      name = TextEditingController(text: v.name),
      kcal = TextEditingController(),
      gramm = TextEditingController(
        text: v.gramm == null ? '' : zahlText(v.gramm!),
      );

  _Zeile(Zutat? zutat, double? gramm)
    : id = zutat?.id,
      name = TextEditingController(text: zutat?.name ?? ''),
      kcal = TextEditingController(
        text: zutat == null ? '' : zahlText(zutat.kcalPro100g),
      ),
      gramm = TextEditingController(text: gramm == null ? '' : zahlText(gramm));

  final String? id;
  final TextEditingController name;
  final TextEditingController kcal;
  final TextEditingController gramm;

  bool get leer =>
      name.text.trim().isEmpty &&
      kcal.text.trim().isEmpty &&
      gramm.text.trim().isEmpty;
  bool get vollstaendig =>
      name.text.trim().isNotEmpty && zahlLesen(kcal.text) != null;

  void dispose() {
    name.dispose();
    kcal.dispose();
    gramm.dispose();
  }
}

/// Die Eingabe der Zutaten als eigenes Stück, damit der
/// Einrichtungsassistent sie auch ohne Fenster zeigen kann.
class ZutatenEingabe extends StatefulWidget {
  const ZutatenEingabe({
    super.key,
    required this.zutaten,
    required this.gramm,
    required this.tagesziel,
    required this.shakesProTag,
    required this.knopfText,
    required this.onFertig,
    this.onAbbrechen,
    this.ueberschrift = true,
    this.vorschlag = const [],
  });

  final List<Zutat> zutaten;

  /// Gibt es noch keine Zutaten, stehen diese schon da (z. B. das
  /// Grundrezept), nur die kcal fehlen.
  final List<ZutatVorschlag> vorschlag;
  final Map<String, double> gramm;
  final int tagesziel;
  final int shakesProTag;
  final String knopfText;
  final void Function(Rezept) onFertig;
  final VoidCallback? onAbbrechen;
  final bool ueberschrift;

  @override
  State<ZutatenEingabe> createState() => _ZutatenEingabeState();
}

class _ZutatenEingabeState extends State<ZutatenEingabe> {
  late final List<_Zeile> _zeilen = widget.zutaten.isNotEmpty
      ? [for (final z in widget.zutaten) _Zeile(z, widget.gramm[z.id])]
      : widget.vorschlag.isNotEmpty
      ? [for (final v in widget.vorschlag) _Zeile.vorschlag(v)]
      : [_Zeile(null, null)];

  bool get _mitVorschlag =>
      widget.zutaten.isEmpty && widget.vorschlag.isNotEmpty;

  @override
  void dispose() {
    for (final z in _zeilen) {
      z.dispose();
    }
    super.dispose();
  }

  /// Leere Zeilen werden einfach weggelassen.
  bool get _fertigbar =>
      _zeilen.every((z) => z.vollstaendig || z.leer) &&
      _zeilen.any((z) => z.vollstaendig);

  Rezept _rezept() {
    final zutaten = <Zutat>[];
    final gramm = <String, double>{};
    for (final z in _zeilen.where((z) => z.vollstaendig)) {
      final zutat = Zutat(
        id: z.id,
        name: z.name.text.trim(),
        kcalPro100g: zahlLesen(z.kcal.text)!,
      );
      zutaten.add(zutat);
      gramm[zutat.id] = zahlLesen(z.gramm.text) ?? 0;
    }
    return (zutaten: zutaten, gramm: gramm);
  }

  @override
  Widget build(BuildContext context) {
    final rezept = _rezept();
    final proShake = kalorien(rezept.gramm, rezept.zutaten);
    final zielProShake = widget.tagesziel / widget.shakesProTag;
    final angepasst = rezeptAnpassen(
      rezept.gramm,
      rezept.zutaten,
      zielProShake,
    );
    const klein = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: gedaempft,
    );
    final zahl = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    const zahlTastatur = TextInputType.numberWithOptions(decimal: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.ueberschrift) ...[
          const Text(
            'Deine Zutaten',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          _mitVorschlag
              ? 'Hier steht schon das Grundrezept für 2000 kcal am Tag. Trag '
                    'bei jeder Zutat die Kalorien pro 100 g von deinem Etikett '
                    'ein. Alles lässt sich ändern, stimm es gern mit deiner '
                    'Betreuung ab.'
              : 'Name und Kalorien pro 100 g, so wie es auf dem Etikett steht. '
                    'Dazu die Gramm pro Shake.',
          style: klein,
        ),
        const SizedBox(height: 16),
        for (final (i, z) in _zeilen.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: z.name,
                        autofocus:
                            widget.zutaten.isEmpty && !_mitVorschlag && i == 0,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: eingabeFeld('Produkt'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zutat entfernen',
                      onPressed: () =>
                          setState(() => _zeilen.removeAt(i).dispose()),
                      icon: const Icon(Icons.close_rounded, color: gedaempft),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: z.kcal,
                        keyboardType: zahlTastatur,
                        inputFormatters: zahl,
                        decoration: eingabeFeld('kcal pro 100 g'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: z.gramm,
                        keyboardType: zahlTastatur,
                        inputFormatters: zahl,
                        decoration: eingabeFeld('g pro Shake'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    // Gleiche Breite wie der Entfernen-Knopf oben.
                    const SizedBox(width: 48),
                  ],
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _zeilen.add(_Zeile(null, null))),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Zutat hinzufügen'),
            style: TextButton.styleFrom(foregroundColor: gruen),
          ),
        ),
        if (proShake > 0) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: infoBlau,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              (proShake - zielProShake).abs() < 5
                  ? 'Passt: ${kcalText(proShake)} pro Shake, '
                        '${kcalText(proShake * widget.shakesProTag)} am Tag.'
                  : 'Das sind ${kcalText(proShake)} pro Shake. Für dein Tagesziel '
                        '(${kcalText(widget.tagesziel.toDouble())} mit ${widget.shakesProTag} Shakes) '
                        'passt die App alle Mengen im gleichen Verhältnis an, '
                        'z. B. ${rezept.zutaten.first.name} auf '
                        '${zahlText(angepasst[rezept.zutaten.first.id] ?? 0)} g.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: infoBlauText,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _fertigbar ? () => widget.onFertig(_rezept()) : null,
          style: hauptKnopf,
          child: Text(widget.knopfText),
        ),
        if (widget.onAbbrechen case final abbrechen?)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: abbrechen,
              style: TextButton.styleFrom(foregroundColor: gedaempft),
              child: const Text('Abbrechen'),
            ),
          ),
      ],
    );
  }
}
