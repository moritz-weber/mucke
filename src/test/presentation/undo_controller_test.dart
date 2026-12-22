import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/undo_controller.dart';

void main() {
  late UndoController sut;
  late List<String> undone;
  late BuildContext context;

  setUp(() {
    sut = UndoController();
    undone = [];
  });

  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: const [Locale('de')],
          home: Scaffold(
            body: Builder(builder: (c) {
              context = c;
              return Container();
            }),
          ),
        ),
      );

  Future<void> show(WidgetTester tester, String message, {bool success = true}) async {
    sut.show(
      context,
      UndoableAction(
        message: message,
        undo: () async {
          if (success) undone.add(message);
          return success;
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapUndo(WidgetTester tester) async {
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
  }

  testWidgets('should undo the action', (tester) async {
    await pumpApp(tester);
    await show(tester, 'A');
    expect(find.text('A'), findsOneWidget);

    await tapUndo(tester);
    expect(undone, ['A']);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('should undo several actions, starting with the latest', (tester) async {
    await pumpApp(tester);
    await show(tester, 'A');
    await show(tester, 'B');
    await show(tester, 'C');
    expect(find.text('C'), findsOneWidget);

    await tapUndo(tester);
    expect(undone, ['C']);
    expect(find.text('B'), findsOneWidget);
    await tapUndo(tester);
    expect(undone, ['C', 'B']);
    expect(find.text('A'), findsOneWidget);
    await tapUndo(tester);
    expect(undone, ['C', 'B', 'A']);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('should disappear on its own and forget the actions', (tester) async {
    await pumpApp(tester);
    await show(tester, 'A');
    await tester.pump(UndoController.duration);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    await show(tester, 'B');
    await tapUndo(tester);
    expect(undone, ['B']);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('should be dismissible', (tester) async {
    await pumpApp(tester);
    await show(tester, 'A');
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(sut.latest, isNull);
    expect(undone, isEmpty);
  });

  testWidgets('should tell if undoing is not possible anymore', (tester) async {
    await pumpApp(tester);
    await show(tester, 'A', success: false);
    await tapUndo(tester);
    expect(find.text('Das lässt sich nicht mehr rückgängig machen.'), findsOneWidget);
    expect(sut.latest, isNull);
  });
}
