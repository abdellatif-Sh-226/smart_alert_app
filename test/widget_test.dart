import 'package:flutter_test/flutter_test.dart';
import 'package:smart_alert_app/main.dart';
import 'package:flutter/material.dart';

//test
void main() {
  testWidgets('App loads Smart Alert UI', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Smart Alert'), findsOneWidget);

    expect(find.text('Enable Notifications Access'), findsOneWidget);

    expect(find.byType(Slider), findsOneWidget);
  });
}
