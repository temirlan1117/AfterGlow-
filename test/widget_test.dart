import 'package:afterglow/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App shell starts successfully', (tester) async {
    await tester.pumpWidget(const AfterGlowApp());
    expect(find.text('AfterGlow'), findsOneWidget);
    expect(find.text('Планировщик фотопрогулок на закате'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
