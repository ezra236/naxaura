import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naxaspend/main.dart';
import 'package:naxaspend/services/auth_service.dart';

void main() {
  testWidgets('App boots without crashing', (WidgetTester tester) async {
    final authService = AuthService();

    await tester.pumpWidget(MyApp(authService: authService));

    // Let async init settle
    await tester.pumpAndSettle();

    // We just verify that something rendered
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
