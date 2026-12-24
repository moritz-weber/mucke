import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/system/datasources/drift/settings_dao.dart';
import 'package:mucke/system/datasources/drift_database.dart';

void main() {
  late MainDatabase database;
  late SettingsDao sut;

  setUp(() {
    database = MainDatabase.withQueryExecutor(NativeDatabase.memory());
    sut = database.settingsDao;
  });

  tearDown(() => database.close());

  test('should enable both swipe directions by default', () async {
    expect(await sut.swipeLeftToRemoveStream.first, true);
    expect(await sut.swipeRightToRemoveStream.first, true);
  });

  test('should change the swipe directions independently', () async {
    await sut.setSwipeLeftToRemove(false);
    expect(await sut.swipeLeftToRemoveStream.first, false);
    expect(await sut.swipeRightToRemoveStream.first, true);

    await sut.setSwipeRightToRemove(false);
    await sut.setSwipeLeftToRemove(true);
    expect(await sut.swipeLeftToRemoveStream.first, true);
    expect(await sut.swipeRightToRemoveStream.first, false);
  });
}
