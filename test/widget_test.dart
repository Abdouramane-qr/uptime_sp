import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uptime_sp/core/widgets/app_button.dart';

void main() {
  testWidgets('AppButton renders label and handles tap', (WidgetTester tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppButton(
            text: 'Continuer',
            onTap: () {
              tapped = true;
            },
          ),
        ),
      ),
    );

    expect(find.text('Continuer'), findsOneWidget);

    await tester.tap(find.byType(AppButton));
    await tester.pump();

    expect(tapped, isTrue);
  });
}
