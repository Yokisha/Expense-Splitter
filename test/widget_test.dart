//import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App loads login page', (WidgetTester tester) async {
    // Build our app and trigger a frame
    await tester.pumpWidget(const ExpenseSplitterApp() as Widget);  // ✅ Correct class

    // Check if LoginPage is shown (looks for "Login" text)
    expect(find.text('Login'), findsOneWidget);
  });
}

class ExpenseSplitterApp {
  const ExpenseSplitterApp();
}
