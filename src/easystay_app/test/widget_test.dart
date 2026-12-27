import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EasyStay smoke test boots', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Text('EasyStay')),
      ),
    );

    expect(find.text('EasyStay'), findsOneWidget);
  });
}