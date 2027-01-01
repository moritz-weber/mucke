import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mucke/defaults.dart';
import 'package:mucke/system/datasources/drift_database.dart';

void main() {
  late MainDatabase database;

  setUp(() {
    database = MainDatabase.withQueryExecutor(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  test('swipe threshold defaults to 40 percent and round-trips', () async {
    expect(
      await database.settingsDao.swipeThresholdStream.first,
      DEFAULT_SWIPE_THRESHOLD_PERCENTAGE,
    );

    await database.settingsDao.setSwipeThreshold(65);

    expect(await database.settingsDao.swipeThresholdStream.first, 65);
  });
}
