// Fenster für die Zutaten: Produktname und kcal pro 100 g vom Etikett.
// Wird später auch in den Einstellungen benutzt.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'daten/modell.dart';
import 'design.dart';
import 'zahlen.dart';

/// Öffnet das Fenster. Gibt die neue Zutatenliste zurück, bei Abbruch null.
Future<List<Zutat>?> zutatenBearbeiten(
  BuildContext context,
  List<Zutat> zutaten,
) => showModalBottomSheet<List<Zutat>>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (_) => _ZutatenFenster(zutaten: zutaten),
);

/// Eine Zeile im Fenster, solange noch getippt wird.
class _Zeile {
  _Zeile(Zutat? zutat)
    : id = zutat?.id,
      name = TextEditingController(text: zutat?.name ?? ''),
      kcal = TextEditingController(
        text: zutat == null ? '' : zahlText(zutat.kcalPro100g),
      );

  final String? id;
  final TextEditingController name;
  final TextEditingController kcal;

  bool get vollstaendig =>
      name.text.trim().isNotEmpty && zahlLesen(kcal.text) != null;

  void dispose() {
    name.dispose();
    kcal.dispose();
  }
}

class _ZutatenFenster extends StatefulWidget {
  const _ZutatenFenster({required this.zutaten});

  final List<Zutat> zutaten;

  @override
  State<_ZutatenFenster> createState() => _ZutatenFensterState();
}

class _ZutatenFensterState extends State<_ZutatenFenster> {
  late final List<_Zeile> _zeilen = widget.zutaten.isEmpty
      ? [_Zeile(null)]
      : widget.zutaten.map(_Zeile.new).toList();

  @override
  void dispose() {
    for (final z in _zeilen) {
      z.dispose();
    }
    super.dispose();
  }

  /// Leere Zeilen werden beim Speichern einfach weggelassen.
  bool get _speicherbar => _zeilen.every(
    (z) =>
        z.vollstaendig ||
        (z.name.text.trim().isEmpty && z.kcal.text.trim().isEmpty),
  );

  void _speichern() {
    Navigator.pop(context, [
      for (final z in _zeilen.where((z) => z.vollstaendig))
        Zutat(
          id: z.id,
          name: z.name.text.trim(),
          kcalPro100g: zahlLesen(z.kcal.text)!,
        ),
    ]);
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Deine Zutaten',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              const Text(
                'Name und Kalorien pro 100 g, so wie es auf dem Etikett steht.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: gedaempft,
                ),
              ),
              const SizedBox(height: 16),
              for (final (i, z) in _zeilen.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: z.name,
                          autofocus: widget.zutaten.isEmpty && i == 0,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: eingabeFeld('Produkt'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: z.kcal,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.,]'),
                            ),
                          ],
                          decoration: eingabeFeld('kcal/100 g'),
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
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _zeilen.add(_Zeile(null))),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Zutat hinzufügen'),
                  style: TextButton.styleFrom(foregroundColor: gruen),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _speicherbar ? _speichern : null,
                style: hauptKnopf,
                child: const Text('Speichern'),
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
