// Fenster zum Bearbeiten einer Zeile im Tagesplan, und die Uhrzeit-Auswahl.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../daten/modell.dart';
import '../design.dart';
import '../zahlen.dart';

/// Was im Bearbeiten-Fenster gewählt wurde.
sealed class Bearbeitung {}

class Gespeichert extends Bearbeitung {
  Gespeichert(this.eintrag);
  final PlanEintrag eintrag;
}

class Geloescht extends Bearbeitung {}

const _artNamen = {
  EintragArt.shake: 'Shake',
  EintragArt.elektrolyte: 'Elektrolyte',
  EintragArt.binder: 'Binder',
  EintragArt.ergaenzung: 'Ergänzung',
  EintragArt.eigener: 'Eigener',
};

/// Öffnet das Fenster von unten. Gibt null zurück, wenn abgebrochen wurde.
/// Bearbeitet wird eine Kopie, das Original bleibt unverändert.
Future<Bearbeitung?> eintragBearbeiten(
  BuildContext context, {
  required PlanEintrag eintrag,
  required bool neu,
  required List<Zutat> zutaten,
}) => showModalBottomSheet<Bearbeitung>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (_) =>
      _BearbeitenFenster(eintrag: eintrag.kopie(), neu: neu, zutaten: zutaten),
);

/// Uhrzeit-Auswahl im 24-Stunden-Format, auf Deutsch.
Future<int?> uhrzeitWaehlen(BuildContext context, int minuten) async {
  final zeit = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minuten ~/ 60, minute: minuten % 60),
    helpText: 'Uhrzeit wählen',
    cancelText: 'Abbrechen',
    confirmText: 'OK',
    hourLabelText: 'Stunde',
    minuteLabelText: 'Minute',
    errorInvalidText: 'Bitte eine gültige Uhrzeit eingeben',
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  return zeit == null ? null : zeit.hour * 60 + zeit.minute;
}

class _BearbeitenFenster extends StatefulWidget {
  const _BearbeitenFenster({
    required this.eintrag,
    required this.neu,
    required this.zutaten,
  });

  final PlanEintrag eintrag;
  final bool neu;
  final List<Zutat> zutaten;

  @override
  State<_BearbeitenFenster> createState() => _BearbeitenFensterState();
}

class _BearbeitenFensterState extends State<_BearbeitenFenster> {
  late final _name = TextEditingController(text: widget.eintrag.name);
  late final _hinweis = TextEditingController(text: widget.eintrag.hinweis);

  /// Geplante Gramm je Zutat (nur bei Shakes sichtbar).
  late final _mengen = {
    for (final z in widget.zutaten)
      z.id: TextEditingController(
        text: _e.mengen[z.id] == null ? '' : zahlText(_e.mengen[z.id]!),
      ),
  };

  PlanEintrag get _e => widget.eintrag;

  bool _erinnernSelbstGewaehlt = false;

  @override
  void dispose() {
    _name.dispose();
    _hinweis.dispose();
    for (final c in _mengen.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _speichern() {
    _e
      ..name = _name.text.trim()
      ..hinweis = _hinweis.text.trim()
      ..mengen = _e.art != EintragArt.shake
          ? {}
          : {
              for (final MapEntry(key: id, value: feld) in _mengen.entries)
                id: ?zahlLesen(feld.text),
            };
    Navigator.pop(context, Gespeichert(_e));
  }

  @override
  Widget build(BuildContext context) {
    const feld = eingabeFeld;

    return Padding(
      // Platz für die Tastatur lassen.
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
              Text(
                widget.neu ? 'Neuer Eintrag' : 'Eintrag bearbeiten',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final art in EintragArt.values)
                    ChoiceChip(
                      avatar: Icon(artAussehen(art).symbol, size: 18),
                      label: Text(_artNamen[art]!),
                      selected: _e.art == art,
                      showCheckmark: false,
                      selectedColor: mintHell,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFB8DCC9)),
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: dunkelgruen,
                      ),
                      onSelected: (_) => setState(() {
                        _e.art = art;
                        // Neue Zeilen: Erinnerung passend zur Art, solange
                        // der Schalter noch nicht selbst umgelegt wurde.
                        if (widget.neu && !_erinnernSelbstGewaehlt) {
                          _e.erinnern = PlanEintrag.erinnernStandard(art);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                autofocus: widget.neu,
                textCapitalization: TextCapitalization.sentences,
                decoration: feld('Name'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _hinweis,
                textCapitalization: TextCapitalization.sentences,
                decoration: feld('Hinweis (freiwillig)'),
              ),
              const SizedBox(height: 12),
              Material(
                color: const Color(0xFFF2FAF5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFB8DCC9), width: 2),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    final minuten = await uhrzeitWaehlen(context, _e.minuten);
                    if (minuten != null) setState(() => _e.minuten = minuten);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.schedule_rounded, color: gruen),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Uhrzeit',
                            style: TextStyle(fontSize: 16, color: gedaempft),
                          ),
                        ),
                        Text(
                          _e.uhrzeit,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!widget.neu)
                const Padding(
                  padding: EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Spätere Einträge rutschen um denselben Abstand mit.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: gedaempft,
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: const EdgeInsets.only(left: 14, right: 4),
                secondary: Icon(
                  _e.erinnern
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color: gruen,
                ),
                title: const Text(
                  'Erinnerung',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  _e.erinnern
                      ? 'Bakti erinnert dich zur Uhrzeit.'
                      : 'Keine Erinnerung für diese Zeile.',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: gedaempft,
                  ),
                ),
                value: _e.erinnern,
                activeThumbColor: Colors.white,
                activeTrackColor: gruen,
                onChanged: (an) => setState(() {
                  _erinnernSelbstGewaehlt = true;
                  _e.erinnern = an;
                }),
              ),
              if (_e.art == EintragArt.shake) ...[
                const SizedBox(height: 18),
                const Text(
                  'Geplante Mengen',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                if (widget.zutaten.isEmpty)
                  const Text(
                    'Noch keine Zutaten angelegt. Das geht bei „Ist-Mengen anpassen“ oder später in den Einstellungen.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: gedaempft,
                    ),
                  ),
                for (final zutat in widget.zutaten)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      controller: _mengen[zutat.id],
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      decoration: feld(zutat.name).copyWith(suffixText: 'g'),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _name.text.trim().isEmpty ? null : _speichern,
                style: hauptKnopf,
                child: const Text('Speichern'),
              ),
              const SizedBox(height: 4),
              // Wrap statt Row: Bei großer Schrift rutscht ein Knopf in die
              // nächste Zeile, statt abgeschnitten zu werden.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  if (!widget.neu)
                    TextButton.icon(
                      onPressed: () => Navigator.pop(context, Geloescht()),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Zeile löschen'),
                      style: TextButton.styleFrom(foregroundColor: gedaempft),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(foregroundColor: gedaempft),
                    child: const Text('Abbrechen'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
