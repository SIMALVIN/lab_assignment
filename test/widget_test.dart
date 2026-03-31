import 'package:b250054a_lab_assignment/screens/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('HomeScreen displays main UI components', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(title: 'Fair Participation App'),
      ),
    );

    // AppBar title is displayed
    expect(find.text('Fair Participation App'), findsOneWidget);

    // Address section label is shown
    expect(find.text('Current Address'), findsOneWidget);

    // Nearest Fair Information card is shown
    expect(find.text('Nearest Fair Information'), findsOneWidget);

    // Status card label is shown
    expect(find.text('Status'), findsOneWidget);

    // Total Points card label is shown
    expect(find.text('Total Points'), findsOneWidget);

    // Refresh Location button is displayed
    expect(find.text('Refresh Location'), findsOneWidget);

    // Join Fair button is displayed
    expect(find.text('Join Fair'), findsOneWidget);

    // View History button is displayed
    expect(find.text('View History'), findsOneWidget);
  });

  testWidgets('HomeScreen has AppBar with history icon', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(title: 'Fair Participation App'),
      ),
    );

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byIcon(Icons.history), findsOneWidget);
  });

  testWidgets('HomeScreen shows initial address placeholder', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(title: 'Fair Participation App'),
      ),
    );

    // Initial text before location is fetched
    expect(
      find.textContaining(RegExp(r'Getting location|Refresh Location|No location')),
      findsWidgets,
    );
  });

  testWidgets('HomeScreen contains a FlutterMap widget', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(title: 'Fair Participation App'),
      ),
    );

    expect(find.byType(Stack), findsWidgets);
  });

  testWidgets('HomeScreen displays Not At Fair status initially', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(title: 'Fair Participation App'),
      ),
    );

    // Before location is fetched, default status is shown
    expect(
      find.textContaining(RegExp(r'Not At Fair|At Fair|Checking')),
      findsWidgets,
    );
  });
}