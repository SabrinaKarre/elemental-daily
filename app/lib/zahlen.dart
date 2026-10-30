// Zahlen auf Deutsch lesen und schreiben (Komma statt Punkt).

/// "12,5" oder "12.5" → 12.5. Leer oder unlesbar → null.
double? zahlLesen(String text) {
  final bereinigt = text.trim().replaceAll(',', '.');
  if (bereinigt.isEmpty) return null;
  final zahl = double.tryParse(bereinigt);
  return zahl == null || zahl < 0 ? null : zahl;
}

/// 12.0 → "12", 12.5 → "12,5".
String zahlText(double zahl) {
  if (zahl == zahl.roundToDouble()) return zahl.toInt().toString();
  return zahl.toStringAsFixed(1).replaceAll('.', ',');
}

/// Kalorien ganzzahlig mit Tausenderpunkt, z. B. "1.236 kcal".
String kcalText(double kcal) {
  final ganz = kcal.round().toString();
  final mitPunkten = ganz.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '$mitPunkten kcal';
}
