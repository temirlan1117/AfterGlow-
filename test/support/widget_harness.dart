import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Dispose ProviderScope before Flutter's invariant check, then let drift's
/// deferred stream cleanup run in the test clock before closing the database.
void testAppWidgets(String description, WidgetTesterCallback callback) {
  testWidgets(description, (tester) async {
    try {
      await callback(tester);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }
  });
}
