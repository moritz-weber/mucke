import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/domain/entities/song.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/widgets/removal_snackbar.dart';

import '../test_songs.dart';

void main() {
  late List<String> undone;
  late BuildContext context;

  setUp(() => undone = []);

  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: const [Locale('en')],
          home: Scaffold(
            body: Builder(builder: (c) {
              context = c;
              return Container();
            }),
          ),
        ),
      );

  Future<void> show(
    WidgetTester tester,
    List<Song> songs, {
    String name = '',
    bool success = true,
  }) async {
    showRemovalSnackBar(
      context,
      songs: songs,
      onUndo: () async {
        undone.add(name);
        return success;
      },
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapUndo(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
  }

  testWidgets('should undo and disappear', (tester) async {
    await pumpApp(tester);
    await show(tester, [song1]);
    expect(find.text('“${song1.title}” removed'), findsOneWidget);

    await tapUndo(tester);
    expect(undone, hasLength(1));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('should show the number of several songs', (tester) async {
    await pumpApp(tester);
    await show(tester, [song1, song2]);
    expect(find.text('2 songs removed'), findsOneWidget);
  });

  testWidgets('should only offer to undo the latest removal', (tester) async {
    await pumpApp(tester);
    await show(tester, [song1], name: 'first');
    await show(tester, [song2], name: 'second');
    await tapUndo(tester);
    expect(undone, ['second']);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('should disappear on its own', (tester) async {
    await pumpApp(tester);
    await show(tester, [song1]);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(undone, isEmpty);
  });

  testWidgets('should show a custom removal message', (tester) async {
    await pumpApp(tester);
    showRemovalSnackBar(
      context,
      message: 'Home widget removed',
      onUndo: () async => true,
    );
    await tester.pumpAndSettle();

    expect(find.text('Home widget removed'), findsOneWidget);
  });

  testWidgets('should tell if undoing is not possible anymore', (tester) async {
    await pumpApp(tester);
    await show(tester, [song1], success: false);
    await tapUndo(tester);
    expect(find.text("This can't be undone anymore."), findsOneWidget);
  });
}
