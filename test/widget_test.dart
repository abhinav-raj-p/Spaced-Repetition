import 'package:flutter_test/flutter_test.dart';
import 'package:spaced_repetition/main.dart';

void main() {
  testWidgets('App loads successfully smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SpacedRepetitionApp());
    expect(find.byType(SpacedRepetitionApp), findsOneWidget);
  });
}
