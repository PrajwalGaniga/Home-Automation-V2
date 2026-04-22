import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homeguard_app/main.dart';

void main() {
  testWidgets('HomeGuard smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const HomeGuardApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
