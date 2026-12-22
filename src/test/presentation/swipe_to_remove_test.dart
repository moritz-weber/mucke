import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/widgets/swipe_to_remove.dart';

const Size screenSize = Size(400, 800);
const double itemHeight = 72.0;

void main() {
  late List<int> removed;
  late ScrollController scrollController;

  setUp(() {
    removed = [];
    scrollController = ScrollController();
  });

  Future<void> pumpList(
    WidgetTester tester, {
    bool enabled = true,
    TextDirection textDirection = TextDirection.ltr,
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
          child: Directionality(textDirection: textDirection, child: child!),
        ),
        home: Scaffold(
          body: ListView.builder(
            controller: scrollController,
            itemCount: 50,
            itemExtent: itemHeight,
            itemBuilder: (context, index) => SwipeToRemove(
              key: ValueKey(index),
              enabled: enabled,
              onRemove: () => removed.add(index),
              child: ListTile(title: Text('Song $index'), onTap: () {}),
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

  testWidgets('should require 60 percent of the width', (tester) async {
    await pumpList(tester);
    await swipe(tester, start, const Offset(232, 0));
    expect(removed, isEmpty);
    await swipe(tester, start, const Offset(248, 0));
    expect(removed, [2]);
  });

  testWidgets('should not remove the item after a short swipe', (tester) async {
    await pumpList(tester);
    final x = itemX(tester, 2);
    await swipe(tester, start, const Offset(160, 0));
    expect(removed, isEmpty);
    expect(itemX(tester, 2), x);
  });

  testWidgets('should not remove the item after a short, but fast fling', (tester) async {
    await pumpList(tester);
    final x = itemX(tester, 2);
    // 4000 pixels per second
    await swipe(tester, start, const Offset(200, 0), duration: const Duration(milliseconds: 50));
    expect(removed, isEmpty);
    expect(itemX(tester, 2), x);
  });

  testWidgets('should not react to swipes in the opposite direction', (tester) async {
    await pumpList(tester);
    final gesture = await tester.startGesture(startRight);
    final x = itemX(tester, 2);
    for (int i = 0; i < 35; i++) await gesture.moveBy(const Offset(-10, 0));
    await tester.pump();
    expect(itemX(tester, 2), x);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(removed, isEmpty);

    await swipe(
      tester,
      startRight,
      const Offset(-370, 0),
      duration: const Duration(milliseconds: 50),
    );
    expect(removed, isEmpty);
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
    for (int i = 0; i < 15; i++) await gesture.moveBy(const Offset(-10, 0));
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

  testWidgets('should be mirrored for right-to-left languages', (tester) async {
    await pumpList(tester, textDirection: TextDirection.rtl);
    await swipe(tester, start, const Offset(340, 0));
    expect(removed, isEmpty);
    await swipe(tester, startRight, const Offset(-340, 0));
    expect(removed, [2]);
  });
}
