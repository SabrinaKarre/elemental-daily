import 'package:flutter_test/flutter_test.dart';

import 'package:elemental_daily/daten/modell.dart';
import 'package:elemental_daily/main.dart';

void main() {
  testWidgets('Startbildschirm zeigt den App-Namen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ElementalDailyApp(daten: AppDaten(angelegtAm: DateTime(2026, 10, 30))),
    );

    expect(find.text('Elemental Daily'), findsOneWidget);
  });
}
