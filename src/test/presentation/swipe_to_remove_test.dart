import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/domain/repositories/music_data_repository.dart';
import 'package:mucke/domain/repositories/settings_repository.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/state/settings_store.dart';
import 'package:mucke/presentation/theming.dart';
import 'package:mucke/presentation/widgets/swipe_to_remove.dart';
import 'package:rxdart/rxdart.dart';

const Size screenSize = Size(400, 800);
const double itemHeight = 72.0;

class FakeSettingsRepository extends Fake implements SettingsRepository {
  @override
  final BehaviorSubject<bool> swipeLeftToRemoveStream = BehaviorSubject.seeded(true);
  @override
  final BehaviorSubject<bool> swipeRightToRemoveStream = BehaviorSubject.seeded(true);
}

class FakeMusicDataRepository extends Fake implements MusicDataRepository {}

void main() {
  late FakeSettingsRepository settingsRepository;
  late List<int> removed;
  late ScrollController scrollController;

  setUp(() {
    removed = [];
    scrollController = ScrollController();
    settingsRepository = FakeSettingsRepository();
    GetIt.I.registerSingleton(
      SettingsStore(
        settingsRepository: settingsRepository,
        musicDataRepository: FakeMusicDataRepository(),
      ),
    );
  });

  tearDown(() => GetIt.I.reset());

  Future<void> pumpList(
    WidgetTester tester, {
    bool enabled = true,
    EdgeInsets systemGestureInsets = EdgeInsets.zero,
  }) async {
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: const [Locale('en')],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(systemGestureInsets: systemGestureInsets),
          child: child!,
        ),
        home: Scaffold(
          body: ListView.builder(
            controller: scrollController,
            itemCount: 50,
            itemBuilder: (context, index) => SwipeToRemove(
              key: ValueKey(index),
              enabled: enabled,
              onRemove: () => removed.add(index),
              child: SizedBox(
                height: itemHeight,
                child: ListTile(title: Text('Song $index')),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Move the finger by [offset] in steps within [duration], like on a real screen.
  Future<void> swipe(
    WidgetTester tester,
    Offset start,
    Offset offset, {
    Duration duration = const Duration(milliseconds: 500),
    bool cancel = false,
  }) async {
    const steps = 20;
    final gesture = await tester.startGesture(start);
    Duration time = Duration.zero;
    for (int i = 0; i < steps; i++) {
      time += duration ~/ steps;
      await gesture.moveBy(offset / steps.toDouble(), timeStamp: time);
      await tester.pump(duration ~/ steps);
    }
    if (cancel)
      await gesture.cancel();
    else
      await gesture.up(timeStamp: time);
    await tester.pumpAndSettle();
  }

  double itemX(WidgetTester tester, int index) => tester.getTopLeft(find.text('Song $index')).dx;

  const start = Offset(40, 2.5 * itemHeight); // on item 2
  const startRight = Offset(380, 2.5 * itemHeight);

  testWidgets('should remove the item after a long swipe to the right', (tester) async {
    await pumpList(tester);
    await swipe(tester, start, const Offset(330, 0));
    expect(removed, [2]);
  });

  testWidgets('should require 50 percent of the width', (tester) async {
    await pumpList(tester);
    await swipe(tester, start, const Offset(192, 0));
    expect(removed, isEmpty);
    await swipe(tester, start, const Offset(208, 0));
    expect(removed, [2]);
  });

  testWidgets('should not remove the item after a short swipe', (tester) async {
    await pumpList(tester);
    final x = itemX(tester, 2);
    await swipe(tester, start, const Offset(120, 0));
    expect(removed, isEmpty);
    expect(itemX(tester, 2), x);
  });

  testWidgets('should not remove the item after a short, but fast fling', (tester) async {
    await pumpList(tester);
    final x = itemX(tester, 2);
    // 3200 pixels per second
    await swipe(tester, start, const Offset(160, 0), duration: const Duration(milliseconds: 50));
    expect(removed, isEmpty);
    expect(itemX(tester, 2), x);
  });

  testWidgets('should remove the item after a long swipe to the left', (tester) async {
    await pumpList(tester);
    await swipe(tester, startRight, const Offset(-192, 0));
    expect(removed, isEmpty);
    await swipe(tester, startRight, const Offset(-208, 0));
    expect(removed, [2]);
  });

  testWidgets('should not react to disabled directions', (tester) async {
    await pumpList(tester);

    settingsRepository.swipeLeftToRemoveStream.add(false);
    await tester.pumpAndSettle();
    await swipe(tester, startRight, const Offset(-340, 0));
    expect(removed, isEmpty);
    await swipe(tester, start, const Offset(340, 0));
    expect(removed, [2]);

    removed.clear();
    settingsRepository.swipeLeftToRemoveStream.add(true);
    settingsRepository.swipeRightToRemoveStream.add(false);
    await pumpList(tester);
    await tester.pumpAndSettle();
    await swipe(tester, start, const Offset(340, 0));
    expect(removed, isEmpty);
    await swipe(tester, startRight, const Offset(-340, 0));
    expect(removed, [2]);
  });

  testWidgets('should not change the direction during a swipe', (tester) async {
    await pumpList(tester);
    final gesture = await tester.startGesture(const Offset(200, 2.5 * itemHeight));
    final x = itemX(tester, 2);
    for (int i = 0; i < 6; i++) await gesture.moveBy(const Offset(10, 0));
    for (int i = 0; i < 25; i++) await gesture.moveBy(const Offset(-10, 0));
    await tester.pump();
    expect(itemX(tester, 2), x);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(removed, isEmpty);
  });

  testWidgets('should turn from dark red to red', (tester) async {
    await pumpList(tester);
    Color? background() => tester
        .widget<Container>(
          find
              .ancestor(
                of: find.byIcon(Icons.playlist_remove_rounded),
                matching: find.byType(Container),
              )
              .first,
        )
        .color;

    final gesture = await tester.startGesture(start);
    for (int i = 0; i < 5; i++) await gesture.moveBy(const Offset(10, 0));
    await tester.pump();
    expect(background()!.r, inInclusiveRange(DARK_RED.r, 0.4));
    for (int i = 0; i < 14; i++) await gesture.moveBy(const Offset(10, 0));
    await tester.pump();
    expect(background()!.r, inInclusiveRange(0.5, 0.7));
    for (int i = 0; i < 2; i++) await gesture.moveBy(const Offset(10, 0));
    await tester.pump();
    expect(background(), RED);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('should close the gap before the item is removed', (tester) async {
    await pumpList(tester);
    final gesture = await tester.startGesture(start);
    for (int i = 0; i < 25; i++) await gesture.moveBy(const Offset(10, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(removed, isEmpty);

    await tester.pumpAndSettle();
    expect(removed, [2]);
    expect(tester.getTopLeft(find.text('Song 3')).dy - tester.getTopLeft(find.text('Song 1')).dy,
        itemHeight);
  });

  testWidgets('should open a gap for a restored item and highlight it', (tester) async {
    Future<void> pumpItem({required bool isRestored}) => tester.pumpWidget(
          MaterialApp(
            home: Column(
              children: [
                SwipeToRemove(
                  isRestored: isRestored,
                  onRemove: () {},
                  child: const SizedBox(height: itemHeight, width: double.infinity),
                ),
              ],
            ),
          ),
        );
    double height() => tester.getSize(find.byType(SwipeToRemove)).height;
    double opacity() {
      final container = find.descendant(
        of: find.byType(AnimatedContainer),
        matching: find.byType(DecoratedBox),
      );
      final decoration = tester.widget<DecoratedBox>(container.first).decoration;
      return (decoration as BoxDecoration).color!.a;
    }

    await pumpItem(isRestored: true);
    expect(height(), 0.0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(height(), closeTo(itemHeight / 2, 1.0));
    await tester.pumpAndSettle();
    expect(height(), itemHeight);
    expect(opacity(), closeTo(0.6, 0.01));

    await pumpItem(isRestored: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(height(), itemHeight);
    expect(opacity(), inExclusiveRange(0.0, 0.6));
    await tester.pumpAndSettle();
    expect(opacity(), 0.0);
  });

  testWidgets('should scroll when moving diagonally', (tester) async {
    await pumpList(tester);
    // even if the finger travels far enough to the right
    await swipe(tester, const Offset(40, 600), const Offset(340, -340));
    expect(removed, isEmpty);
    expect(scrollController.offset, greaterThan(250));
  });

  testWidgets('should scroll when drifting sideways', (tester) async {
    await pumpList(tester);
    await swipe(tester, const Offset(200, 600), const Offset(60, -300));
    expect(removed, isEmpty);
    expect(scrollController.offset, greaterThan(250));
  });

  testWidgets('should not remove the item when moving the finger back', (tester) async {
    await pumpList(tester);
    final gesture = await tester.startGesture(start);
    for (int i = 0; i < 34; i++) await gesture.moveBy(const Offset(10, 0));
    await tester.pump();
    expect(find.text('Release to remove'), findsOneWidget);
    for (int i = 0; i < 20; i++) await gesture.moveBy(const Offset(-10, 0));
    await tester.pump();
    expect(find.text('Keep swiping to remove'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(removed, isEmpty);
  });

  testWidgets('should not remove the item when the system interrupts the swipe', (tester) async {
    await pumpList(tester);
    await swipe(tester, start, const Offset(340, 0), cancel: true);
    expect(removed, isEmpty);

    // the next swipe has to work again
    await swipe(tester, start, const Offset(340, 0));
    expect(removed, [2]);
  });

  testWidgets('should ignore swipes starting in the back gesture area', (tester) async {
    await pumpList(tester, systemGestureInsets: const EdgeInsets.symmetric(horizontal: 30));
    await swipe(tester, const Offset(20, 2.5 * itemHeight), const Offset(370, 0));
    expect(removed, isEmpty);
    await swipe(tester, start, const Offset(340, 0));
    expect(removed, [2]);
  });

  testWidgets('should do nothing when disabled', (tester) async {
    await pumpList(tester, enabled: false);
    await swipe(tester, start, const Offset(340, 0));
    expect(removed, isEmpty);
  });
}
