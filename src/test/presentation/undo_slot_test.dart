import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/undo_controller.dart';
import 'package:mucke/presentation/widgets/swipe_to_remove.dart';
import 'package:mucke/presentation/widgets/undo_bar.dart';
import 'package:reorderables/reorderables.dart';

const double itemHeight = 72.0;

void main() {
  late ValueNotifier<List<String>> songs;
  late List<List<int>> moves;

  setUp(() {
    songs = ValueNotifier(['A', 'B', 'C', 'D', 'E']);
    moves = [];
    GetIt.I.registerSingleton(UndoController());
  });

  tearDown(() => GetIt.I.reset());

  void remove(BuildContext context, int index) {
    final song = songs.value[index];
    // the list is updated with a delay, just like with the database
    Future<void> update(void Function(List<String>) change) => Future.delayed(
          const Duration(milliseconds: 30),
          () => songs.value = List.of(songs.value)..also(change),
        );
    final removal = update((list) => list.removeAt(index));
    GetIt.I<UndoController>().show(
      context,
      UndoableAction(
        message: '$song entfernt',
        undo: () async {
          await removal;
          await update((list) => list.insert(index, song));
          return true;
        },
        list: 'list',
        position: index,
      ),
    );
  }

  Future<void> pumpList(WidgetTester tester, {double textScale = 1.0}) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: const [Locale('de')],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: ValueListenableBuilder<List<String>>(
            valueListenable: songs,
            builder: (context, list, _) => CustomScrollView(
              slivers: [
                ReorderableSliverList(
                  delegate: ReorderableSliverChildBuilderDelegate(
                    (context, index) => UndoSlot(
                      list: 'list',
                      position: index,
                      child: SwipeToRemove(
                        key: ValueKey(list[index]),
                        onRemove: () => remove(context, index),
                        child: SizedBox(
                          height: itemHeight,
                          child: ColoredBox(
                            color: Colors.black,
                            child: Center(child: Text(list[index])),
                          ),
                        ),
                      ),
                    ),
                    childCount: list.length,
                  ),
                  onReorder: (from, to) => moves.add([from, to]),
                ),
                SliverToBoxAdapter(child: UndoSlot.end(list: 'list', length: list.length)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double y(WidgetTester tester, String text) => tester.getCenter(find.text(text)).dy;

  Future<void> swipe(WidgetTester tester, String song) async {
    final gesture = await tester.startGesture(Offset(30, y(tester, song)));
    for (int i = 0; i < 25; i++) await gesture.moveBy(const Offset(10, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
  }

  testWidgets('should replace the removed item without moving the others', (tester) async {
    await pumpList(tester);
    final before = {for (final song in songs.value) song: y(tester, song)};

    void verify() {
      expect(find.text('C'), findsNothing);
      expect(y(tester, 'Rückgängig'), before['C']);
      for (final song in ['A', 'B', 'D', 'E']) expect(y(tester, song), before[song]);
    }

    await swipe(tester, 'C');
    verify();
    await tester.pump(const Duration(milliseconds: 50));
    expect(songs.value, ['A', 'B', 'D', 'E']);
    verify();

    await tester.tap(find.text('Rückgängig'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.byType(UndoBar), findsNothing);
    for (final song in before.keys) expect(y(tester, song), before[song]);
  });

  testWidgets('should work for the last item', (tester) async {
    await pumpList(tester);
    final position = y(tester, 'E');
    await swipe(tester, 'E');
    expect(y(tester, 'Rückgängig'), position);
    await tester.pump(const Duration(milliseconds: 50));
    expect(songs.value, ['A', 'B', 'C', 'D']);
    expect(y(tester, 'Rückgängig'), position);

    await tester.tap(find.text('Rückgängig'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(y(tester, 'E'), position);
  });

  testWidgets('should undo several removals, starting with the latest', (tester) async {
    await pumpList(tester);
    for (final song in ['B', 'D', 'A']) {
      await swipe(tester, song);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('$song entfernt'), findsOneWidget);
      expect(find.byType(UndoBar), findsOneWidget);
    }
    expect(songs.value, ['C', 'E']);

    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text('Rückgängig'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
    }
    expect(songs.value, ['A', 'B', 'C', 'D', 'E']);
    expect(find.byType(UndoBar), findsNothing);
  });

  testWidgets('should disappear on its own or when dismissed', (tester) async {
    await pumpList(tester);
    await swipe(tester, 'B');
    await tester.pump(UndoController.duration);
    await tester.pumpAndSettle();
    expect(find.byType(UndoBar), findsNothing);

    await swipe(tester, 'C');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(UndoBar), findsNothing);
    expect(songs.value, ['A', 'D', 'E']);
  });

  testWidgets('should not drag the item below', (tester) async {
    await pumpList(tester);

    Future<void> drag(Offset start) async {
      final gesture = await tester.startGesture(start);
      await tester.pump(const Duration(seconds: 1));
      for (int i = 0; i < 16; i++) {
        await gesture.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await swipe(tester, 'B');
    await tester.pump(const Duration(milliseconds: 50));
    await drag(tester.getCenter(find.text('B entfernt')));
    expect(moves, isEmpty);
    await drag(tester.getCenter(find.text('A')));
    expect(moves, hasLength(1));
    GetIt.I<UndoController>().dismiss();
  });

  testWidgets('should fit on small screens with large fonts', (tester) async {
    await pumpList(tester, textScale: 1.3);
    await swipe(tester, 'B');
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(UndoBar)).height, itemHeight);
    await tester.pump(const Duration(milliseconds: 50));
    GetIt.I<UndoController>().dismiss();
  });
}

extension<T> on T {
  void also(void Function(T) f) => f(this);
}
