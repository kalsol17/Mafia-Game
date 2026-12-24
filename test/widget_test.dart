import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_game/app/home_screen.dart';
import 'package:mafia_game/app/mafia_app.dart';
import 'package:mafia_game/app/rules_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('splash shows MAFIA and continues to home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MafiaApp());

    expect(find.text('MAFIA'), findsOneWidget);
    expect(find.text('Trust no one.'), findsOneWidget);

    // Advance past the splash timer and route transition.
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('CREATE GAME'), findsOneWidget);
    expect(find.text('JOIN GAME'), findsOneWidget);
    expect(find.text('HOW TO PLAY'), findsOneWidget);
  });

  testWidgets('create and join are enabled, settings is not', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    final buttons = tester
        .widgetList<OutlinedButton>(find.byType(OutlinedButton))
        .toList();
    // Create, Join, Pass the Phone, How to Play, Settings.
    expect(buttons, hasLength(5));
    expect(buttons[0].onPressed, isNotNull);
    expect(buttons[1].onPressed, isNotNull);
    expect(buttons[2].onPressed, isNotNull);
    expect(buttons[3].onPressed, isNotNull);
    expect(buttons[4].onPressed, isNull);
  });

  testWidgets('create game opens the create room screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    await tester.tap(find.text('CREATE GAME'));
    await tester.pumpAndSettle();

    expect(find.text('YOUR NAME'), findsOneWidget);
    expect(find.text('CREATE ROOM'), findsOneWidget);
  });

  testWidgets('how to play opens the rules screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    await tester.ensureVisible(find.text('HOW TO PLAY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HOW TO PLAY'));
    await tester.pumpAndSettle();

    expect(find.byType(RulesScreen), findsOneWidget);
    expect(find.text('THE IDEA'), findsOneWidget);
    expect(find.text('ROLES'), findsOneWidget);
  });
}
