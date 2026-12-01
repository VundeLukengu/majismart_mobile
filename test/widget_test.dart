import 'package:flutter_test/flutter_test.dart';
import 'package:majismart/app.dart';

void main() {
  testWidgets('App loads cleanly test', (WidgetTester tester) async {
    await tester.pumpWidget(const MajiSmartApp());
    expect(find.byType(MajiSmartApp), findsOneWidget);
  });
}
