// Das Grundgerüst mit der Leiste unten: Kalender, Heute, Entwicklung,
// Einstellungen (wie im Entwurf Minz-Einstellungen).

import 'package:flutter/material.dart';

import 'design.dart';
import 'einstellungen/einstellungen_seite.dart';
import 'heute/heute_seite.dart';
import 'kalender/kalender_seite.dart';
import 'zustand.dart';

class Hauptseite extends StatefulWidget {
  const Hauptseite({super.key, required this.zustand});

  final AppZustand zustand;

  @override
  State<Hauptseite> createState() => _HauptseiteState();
}

class _HauptseiteState extends State<Hauptseite> {
  // Die App öffnet immer bei „Heute“.
  int _bereich = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack behält jeden Bereich, wie er war (z. B. die
      // Scroll-Position), wenn man hin und her wechselt.
      body: IndexedStack(
        index: _bereich,
        children: [
          KalenderSeite(zustand: widget.zustand, sichtbar: _bereich == 0),
          HeuteSeite(zustand: widget.zustand),
          const _KommtBald(titel: 'Entwicklung'),
          EinstellungenSeite(zustand: widget.zustand),
        ],
      ),
      bottomNavigationBar: _Leiste(
        gewaehlt: _bereich,
        onGewaehlt: (i) => setState(() => _bereich = i),
      ),
    );
  }
}

class _Leiste extends StatelessWidget {
  const _Leiste({required this.gewaehlt, required this.onGewaehlt});

  final int gewaehlt;
  final void Function(int) onGewaehlt;

  static const _eintraege = [
    (Icons.calendar_month_outlined, 'Kalender'),
    (Icons.wb_sunny_outlined, 'Heute'),
    (Icons.trending_up_rounded, 'Entwicklung'),
    (Icons.settings_outlined, 'Einstellungen'),
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            children: [
              for (final (i, (symbol, text)) in _eintraege.indexed)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Semantics(
                      selected: i == gewaehlt,
                      button: true,
                      child: Material(
                        color: i == gewaehlt ? mintHell : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => onGewaehlt(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  symbol,
                                  size: 22,
                                  color: i == gewaehlt
                                      ? const Color(0xFF145440)
                                      : gedaempft,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: i == gewaehlt
                                        ? FontWeight.w900
                                        : FontWeight.w800,
                                    color: i == gewaehlt
                                        ? const Color(0xFF145440)
                                        : gedaempft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Platzhalter für Bereiche, die in späteren Schritten gebaut werden.
class _KommtBald extends StatelessWidget {
  const _KommtBald({required this.titel});

  final String titel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titel,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Hier wird noch gebaut. 🌱',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: gedaempft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
