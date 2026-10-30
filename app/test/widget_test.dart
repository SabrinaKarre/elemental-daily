import 'package:flutter_test/flutter_test.dart';

import 'package:elemental_daily/main.dart';

void main() {
  testWidgets('Startbildschirm zeigt den App-Namen', (WidgetTester tester) async {
    await tester.pumpWidget(const ElementalDailyApp());

    expect(find.text('Elemental Daily'), findsOneWidget);
  });
}
