// Bakti, nachgezeichnet aus referenz/design-entwuerfe/Bakti-Stimmungen.html
// (Koordinaten im Raster 84 × 74 wie dort).

import 'dart:math';

import 'package:flutter/material.dart';

import '../design.dart';
import 'bakti_spruch.dart';

/// Bakti in einer Stimmung. Erhöht sich [hopfer], macht Bakti einen Hüpfer.
class Bakti extends StatefulWidget {
  const Bakti({
    super.key,
    required this.stimmung,
    this.hopfer = 0,
    this.breite = 80,
  });

  final BaktiStimmung stimmung;
  final int hopfer;
  final double breite;

  @override
  State<Bakti> createState() => _BaktiState();
}

class _BaktiState extends State<Bakti> with SingleTickerProviderStateMixin {
  late final _hupf = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didUpdateWidget(Bakti alt) {
    super.didUpdateWidget(alt);
    if (widget.hopfer > alt.hopfer) _hupf.forward(from: 0);
  }

  @override
  void dispose() {
    _hupf.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Bakti, die kleine runde Darmbakterie',
      child: AnimatedBuilder(
        animation: _hupf,
        builder: (context, child) {
          // Hoch, landen mit kleinem Platt-Drücken, nachfedern.
          final t = _hupf.value;
          final hoehe = t < 0.35
              ? sin(t / 0.35 * pi / 2) * 14
              : t < 0.6
              ? (1 - (t - 0.35) / 0.25) * 14
              : t < 0.8
              ? sin((t - 0.6) / 0.2 * pi) * 4
              : 0.0;
          final platt = t > 0.45 && t < 0.75
              ? sin((t - 0.45) / 0.3 * pi) * 0.07
              : 0.0;
          return Transform.translate(
            offset: Offset(0, -hoehe),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.diagonal3Values(1 + platt, 1 - platt, 1),
              child: child,
            ),
          );
        },
        child: CustomPaint(
          size: Size(widget.breite, widget.breite * 74 / 84),
          painter: _BaktiMaler(widget.stimmung),
        ),
      ),
    );
  }
}

class _BaktiMaler extends CustomPainter {
  _BaktiMaler(this.stimmung);

  final BaktiStimmung stimmung;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 84);
    final linie = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final flaeche = Paint();

    void kurve(
      double x1,
      double y1,
      double qx,
      double qy,
      double x2,
      double y2,
      Paint p,
    ) {
      canvas.drawPath(
        Path()
          ..moveTo(x1, y1)
          ..quadraticBezierTo(qx, qy, x2, y2),
        p,
      );
    }

    void oval(double cx, double cy, double rx, double ry, Color farbe) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
        flaeche..color = farbe,
      );
    }

    // Geißeln
    linie
      ..color = baktiMint
      ..strokeWidth = 4;
    switch (stimmung) {
      case BaktiStimmung.verschlafen:
        kurve(14, 30, 8, 30, 6, 38, linie);
        kurve(70, 30, 76, 30, 78, 38, linie);
        kurve(10, 50, 4, 54, 4, 60, linie);
        kurve(74, 50, 80, 54, 80, 60, linie);
        kurve(32, 14, 30, 8, 34, 6, linie);
        kurve(52, 14, 54, 8, 50, 6, linie);
      case BaktiStimmung.froehlich || BaktiStimmung.feiert:
        final hoch = stimmung == BaktiStimmung.feiert;
        kurve(
          14,
          26,
          hoch ? 4 : 6,
          hoch ? 18 : 20,
          hoch ? 6 : 8,
          hoch ? 8 : 12,
          linie,
        );
        kurve(
          70,
          26,
          hoch ? 80 : 78,
          hoch ? 18 : 20,
          hoch ? 78 : 76,
          hoch ? 8 : 12,
          linie,
        );
        kurve(10, 46, 2, 48, 2, 56, linie);
        kurve(74, 46, 82, 48, 82, 56, linie);
        kurve(30, 10, 28, 2, 34, 0, linie);
        kurve(54, 10, 56, 2, 50, 0, linie);
    }

    linie.color = dunkelgruen;
    if (stimmung == BaktiStimmung.verschlafen) {
      oval(42, 42, 32, 27, baktiMint);
      linie.strokeWidth = 3;
      kurve(27, 40, 32, 43, 37, 40, linie);
      kurve(47, 40, 52, 43, 57, 40, linie);
      oval(24, 48, 5, 3, baeckchen);
      oval(60, 48, 5, 3, baeckchen);
      oval(42, 51, 3, 2.5, dunkelgruen);
      _schreibe(canvas, 'z', 66, 3, 12);
      _schreibe(canvas, 'z', 74, -3, 9);
      return;
    }

    oval(42, 40, 32, 28, baktiMint);
    oval(42, 46, 22, 16, Colors.white.withValues(alpha: 0.25));
    oval(24, 46, 5, 3, baeckchen);
    oval(60, 46, 5, 3, baeckchen);
    if (stimmung == BaktiStimmung.feiert) {
      linie.strokeWidth = 3.5;
      kurve(26, 37, 32, 30, 38, 37, linie);
      kurve(46, 37, 52, 30, 58, 37, linie);
      canvas.drawPath(
        Path()
          ..moveTo(34, 45)
          ..quadraticBezierTo(42, 57, 50, 45)
          ..close(),
        flaeche..color = dunkelgruen,
      );
    } else {
      oval(32, 36, 4.5, 4.5, dunkelgruen);
      oval(52, 36, 4.5, 4.5, dunkelgruen);
      oval(33.5, 34.5, 1.5, 1.5, Colors.white);
      oval(53.5, 34.5, 1.5, 1.5, Colors.white);
      linie.strokeWidth = 3;
      kurve(36, 47, 42, 53, 48, 47, linie);
    }
  }

  void _schreibe(
    Canvas canvas,
    String text,
    double x,
    double y,
    double groesse,
  ) {
    TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: groesse,
            fontWeight: FontWeight.w900,
            color: gedaempft,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout()
      ..paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(_BaktiMaler alt) => alt.stimmung != stimmung;
}
