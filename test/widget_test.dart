import 'package:flutter_test/flutter_test.dart';

import 'package:flutter11/main.dart';

void main() {
  testWidgets('EZ-Study App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that our app title/welcome screen text exists.
    expect(find.text('EZ-Study'), findsOneWidget);
    expect(find.text("I'm a Student"), findsOneWidget);
    expect(find.text("I'm a Professor"), findsOneWidget);
  });
}
