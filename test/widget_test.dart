// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:blood_donation/widgets/custom_button.dart';
import 'package:blood_donation/widgets/custom_text_field.dart';

void main() {
  testWidgets('CustomButton smoke test', (WidgetTester tester) async {
    bool pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomButton(
            text: 'Test Button',
            onPressed: () => pressed = true,
          ),
        ),
      ),
    );

    expect(find.text('Test Button'), findsOneWidget);
    await tester.tap(find.byType(CustomButton));
    expect(pressed, isTrue);
  });

  testWidgets('CustomTextField smoke test', (WidgetTester tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomTextField(
            controller: controller,
            label: 'Test Label',
            hint: 'Test Hint',
          ),
        ),
      ),
    );

    expect(find.text('Test Label'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Hello World');
    expect(controller.text, 'Hello World');
  });
}
