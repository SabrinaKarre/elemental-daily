// Die Tagesansicht nach dem Entwurf Minzgarten-Heute.

import 'dart:async';

import 'package:flutter/material.dart';

import '../daten/modell.dart';
import '../design.dart';
import '../zustand.dart';
import 'bakti.dart';
import 'bakti_spruch.dart';

class HeuteSeite extends StatefulWidget {
  const HeuteSeite({super.key, required this.zustand});

  final AppZustand zustand;

  @override
  State<HeuteSeite> createState() => _HeuteSeiteState();
}

class _HeuteSeiteState extends State<HeuteSeite> {
  late final Timer _minutenTakt;
  bool _erledigteOffen = false;
  int _hopfer = 0;

  @override
  void initState() {
    super.initState();
    // Jede Minute neu zeichnen: Baktis Spruch hängt von der Uhrzeit ab,
    // und um Mitternacht beginnt ein neuer Tag.
    _minutenTakt = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _minutenTakt.cancel();
    super.dispose();
  }

  void _abhaken(PlanEintrag eintrag, {required bool erledigt}) {
    if (erledigt) _hopfer++;
    widget.zustand.abhaken(eintrag.id, erledigt: erledigt);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.zustand,
      builder: (context, _) {
        final zustand = widget.zustand;
        final tag = zustand.heute;
        final plan = zustand.sortierterPlan(tag);
        final erledigte = plan
            .where((e) => tag.erledigt.contains(e.id))
            .toList();
        final offene = plan.where((e) => !tag.erledigt.contains(e.id)).toList();
        final jetzt = zustand.jetzt;
        final minutenJetzt = jetzt.hour * 60 + jetzt.minute;
        final spruch = baktiSpruch(
          erledigt: erledigte.length,
          gesamt: plan.length,
          // Erst wenn auch der letzte Eintrag des Tages über eine Stunde
          // her ist, nicht schon, wenn nur der letzte offene vorbei ist.
          allesVorbei:
              offene.isNotEmpty && plan.last.minuten + 60 < minutenJetzt,
        );

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
              children: [
                _Kopf(
                  tagNummer: zustand.heuteTagNummer,
                  erledigt: erledigte.length,
                  gesamt: plan.length,
                ),
                const SizedBox(height: 14),
                _BaktiKarte(spruch: spruch, hopfer: _hopfer),
                if (offene.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _AlsNaechstes(
                    eintrag: offene.first,
                    onErledigt: () => _abhaken(offene.first, erledigt: true),
                  ),
                ],
                const SizedBox(height: 14),
                _Liste(
                  erledigte: erledigte,
                  offene: offene.skip(1).toList(),
                  erledigteOffen: _erledigteOffen,
                  onErledigteUmschalten: () =>
                      setState(() => _erledigteOffen = !_erledigteOffen),
                  onAbhaken: _abhaken,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

const _weiss = Colors.white;

class _Kopf extends StatelessWidget {
  const _Kopf({
    required this.tagNummer,
    required this.erledigt,
    required this.gesamt,
  });

  final int tagNummer;
  final int erledigt;
  final int gesamt;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Tag $tagNummer',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        SizedBox(
          width: 60,
          height: 60,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: _weiss,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.expand(),
              ),
              // Der Ring füllt sich fließend.
              TweenAnimationBuilder<double>(
                tween: Tween(end: gesamt == 0 ? 0 : erledigt / gesamt),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                builder: (context, wert, _) => SizedBox(
                  width: 50,
                  height: 50,
                  child: CircularProgressIndicator(
                    value: wert,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: gelb,
                    backgroundColor: _weiss,
                  ),
                ),
              ),
              Text(
                '$erledigt/$gesamt',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BaktiKarte extends StatelessWidget {
  const _BaktiKarte({required this.spruch, required this.hopfer});

  final BaktiSpruch spruch;
  final int hopfer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: _weiss,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Bakti(stimmung: spruch.stimmung, hopfer: hopfer),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spruch.titel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  spruch.text,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: gedaempft,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlsNaechstes extends StatelessWidget {
  const _AlsNaechstes({required this.eintrag, required this.onErledigt});

  final PlanEintrag eintrag;
  final VoidCallback onErledigt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: koralle,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ALS NÄCHSTES · ${eintrag.uhrzeit}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    color: koralleTextGedaempft,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  eintrag.name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: koralleText,
                  ),
                ),
                if (eintrag.hinweis.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    eintrag.hinweis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: koralleTextGedaempft,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          _NachgebenderKnopf(
            onTap: onErledigt,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: gelb,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Text(
                'Erledigt',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: gelbText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Liste extends StatelessWidget {
  const _Liste({
    required this.erledigte,
    required this.offene,
    required this.erledigteOffen,
    required this.onErledigteUmschalten,
    required this.onAbhaken,
  });

  final List<PlanEintrag> erledigte;

  /// Die offenen Einträge nach dem, der in „Als Nächstes“ steht.
  final List<PlanEintrag> offene;
  final bool erledigteOffen;
  final VoidCallback onErledigteUmschalten;
  final void Function(PlanEintrag, {required bool erledigt}) onAbhaken;

  @override
  Widget build(BuildContext context) {
    if (erledigte.isEmpty && offene.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _weiss,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (erledigte.isNotEmpty) ...[
            Material(
              color: const Color(0xFFF2FAF5),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onErledigteUmschalten,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.check_rounded, size: 20, color: gruen),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${erledigte.length} erledigt',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: gruen,
                            ),
                          ),
                        ),
                        Icon(
                          erledigteOffen
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: gruen,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: erledigteOffen
                  ? Column(
                      children: [
                        for (final e in erledigte)
                          _ErledigteZeile(
                            eintrag: e,
                            onZurueck: () => onAbhaken(e, erledigt: false),
                          ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
          for (final (i, e) in offene.indexed) ...[
            if (i > 0 || erledigte.isNotEmpty)
              const Divider(
                height: 18,
                thickness: 2,
                indent: 14,
                endIndent: 14,
                color: Color(0xFFEEF5F1),
              ),
            _OffeneZeile(
              eintrag: e,
              onAbhaken: () => onAbhaken(e, erledigt: true),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErledigteZeile extends StatelessWidget {
  const _ErledigteZeile({required this.eintrag, required this.onZurueck});

  final PlanEintrag eintrag;
  final VoidCallback onZurueck;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              eintrag.uhrzeit,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: durchgestrichen,
              ),
            ),
          ),
          Expanded(
            child: Text(
              eintrag.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: durchgestrichen,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          ),
          TextButton(
            onPressed: onZurueck,
            style: TextButton.styleFrom(foregroundColor: gedaempft),
            child: const Text(
              'Zurück',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OffeneZeile extends StatelessWidget {
  const _OffeneZeile({required this.eintrag, required this.onAbhaken});

  final PlanEintrag eintrag;
  final VoidCallback onAbhaken;

  @override
  Widget build(BuildContext context) {
    final aussehen = artAussehen(eintrag.art);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: '${eintrag.name} abhaken',
            child: _NachgebenderKnopf(
              onTap: onAbhaken,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _weiss,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF9ED9BA),
                    width: 2.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: aussehen.hintergrund,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(aussehen.symbol, size: 20, color: aussehen.farbe),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eintrag.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (eintrag.hinweis.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: infoBlau,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      eintrag.hinweis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: infoBlauText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            eintrag.uhrzeit,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: gedaempft,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ein Knopf, der beim Tippen sanft nachgibt.
class _NachgebenderKnopf extends StatefulWidget {
  const _NachgebenderKnopf({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_NachgebenderKnopf> createState() => _NachgebenderKnopfState();
}

class _NachgebenderKnopfState extends State<_NachgebenderKnopf> {
  bool _gedrueckt = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _gedrueckt = true),
      onTapUp: (_) => setState(() => _gedrueckt = false),
      onTapCancel: () => setState(() => _gedrueckt = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _gedrueckt ? 0.96 : 1,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
