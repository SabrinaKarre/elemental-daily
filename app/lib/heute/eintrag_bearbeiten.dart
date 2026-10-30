// Fenster zum Bearbeiten einer Zeile im Tagesplan, und die Uhrzeit-Auswahl.

import 'package:flutter/material.dart';

import '../daten/modell.dart';
import '../design.dart';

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
}) => showModalBottomSheet<Bearbeitung>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (_) => _BearbeitenFenster(eintrag: eintrag.kopie(), neu: neu),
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
  const _BearbeitenFenster({required this.eintrag, required this.neu});

  final PlanEintrag eintrag;
  final bool neu;

  @override
  State<_BearbeitenFenster> createState() => _BearbeitenFensterState();
}

class _BearbeitenFensterState extends State<_BearbeitenFenster> {
  late final _name = TextEditingController(text: widget.eintrag.name);
  late final _hinweis = TextEditingController(text: widget.eintrag.hinweis);

  PlanEintrag get _e => widget.eintrag;

  @override
  void dispose() {
    _name.dispose();
    _hinweis.dispose();
    super.dispose();
  }

  void _speichern() {
    _e
      ..name = _name.text.trim()
      ..hinweis = _hinweis.text.trim();
    Navigator.pop(context, Gespeichert(_e));
  }

  @override
  Widget build(BuildContext context) {
    final rahmen = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFB8DCC9), width: 2),
    );
    InputDecoration feld(String text) => InputDecoration(
      labelText: text,
      filled: true,
      fillColor: const Color(0xFFF2FAF5),
      border: rahmen,
      enabledBorder: rahmen,
      focusedBorder: rahmen.copyWith(
        borderSide: const BorderSide(color: gruen, width: 2),
      ),
    );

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
                      onSelected: (_) => setState(() => _e.art = art),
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
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _name.text.trim().isEmpty ? null : _speichern,
                style: FilledButton.styleFrom(
                  backgroundColor: koralle,
                  foregroundColor: koralleText,
                  minimumSize: const Size.fromHeight(52),
                  textStyle: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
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
