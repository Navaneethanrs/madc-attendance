import 'package:flutter_test/flutter_test.dart';
import 'package:madc_attendance/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MadcApp());
    expect(find.byType(MadcApp), findsOneWidget);
  });
}
