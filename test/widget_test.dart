import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/app/mafia_app.dart';

void main() {
  testWidgets('shows the labelled Sprint 1 foundation screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MafiaApp());

    expect(find.text('MAFIA'), findsOneWidget);
    expect(find.text('Sprint 1 — Foundation'), findsOneWidget);
  });
}
