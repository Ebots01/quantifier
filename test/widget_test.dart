import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantifier/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const QuantifierApp()); // FIXED: was MyApp()

    // Verify that home screen loads
    expect(find.text('QUANTIFIER'), findsOneWidget);
    expect(find.text('START NEW ANALYSIS'), findsOneWidget);
  });
}
