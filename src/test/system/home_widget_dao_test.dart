import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/domain/entities/home_widgets/home_widget.dart';
import 'package:mucke/domain/entities/shuffle_mode.dart';
import 'package:mucke/system/datasources/drift/home_widget_dao.dart';
import 'package:mucke/system/datasources/drift_database.dart';
import 'package:mucke/system/models/home_widgets/artist_of_day_model.dart';
import 'package:mucke/system/models/home_widgets/home_widget_model.dart';
import 'package:mucke/system/models/home_widgets/whats_new_model.dart';

void main() {
  late MainDatabase database;
  late HomeWidgetDao sut;

  setUp(() async {
    database = MainDatabase.withQueryExecutor(NativeDatabase.memory());
    sut = database.homeWidgetDao;

    await database.batch((batch) => batch.insertAll(database.homeWidgets, [
          const HomeWidgetsCompanion(
            position: Value(0),
            type: Value('HomeWidgetType.album_of_day'),
            data: Value('{}'),
          ),
          const HomeWidgetsCompanion(
            position: Value(1),
            type: Value('HomeWidgetType.artist_of_day'),
            data: Value('{"shuffleMode": "ShuffleMode.plus"}'),
          ),
          const HomeWidgetsCompanion(
            position: Value(2),
            type: Value('HomeWidgetType.whats_new'),
            data: Value('{"dismissed":true,"autoDismiss":false}'),
          ),
        ]));
  });

  tearDown(() => database.close());

  Future<List<HomeWidgetModel>> widgets() => sut.homeWidgetsStream.first;

  Future<List<HomeWidgetType>> types() async =>
      (await widgets()).map((widget) => widget.type).toList();

  test('should remove and restore a widget at its original position', () async {
    final original = await widgets();
    final removed = await sut.removeHomeWidget(original[1]);

    expect(removed.position, 1);
    expect(await types(), [
      HomeWidgetType.album_of_day,
      HomeWidgetType.whats_new,
    ]);

    await sut.restoreHomeWidget(removed);

    expect(await types(), [
      HomeWidgetType.album_of_day,
      HomeWidgetType.artist_of_day,
      HomeWidgetType.whats_new,
    ]);
    expect((await widgets())[1].position, 1);
  });

  test('should always restore when the list became shorter', () async {
    final original = await widgets();
    final removed = await sut.removeHomeWidget(original[1]);
    await sut.removeHomeWidget((await widgets())[0]);

    await sut.restoreHomeWidget(removed);

    expect(await types(), [
      HomeWidgetType.whats_new,
      HomeWidgetType.artist_of_day,
    ]);
    expect((await widgets())[1].position, 1);
  });

  test('should preserve the removed widget data', () async {
    final original = await widgets();
    final removed = await sut.removeHomeWidget(original[2]);

    await sut.restoreHomeWidget(removed);

    final restored = (await widgets())[2] as HomeWhatsNewModel;
    expect(restored.dismissed, isTrue);
    expect(restored.autoDismiss, isFalse);
    expect(restored.position, 2);
  });

  test('should restore at the original position after reordering', () async {
    final original = await widgets();
    final removed = await sut.removeHomeWidget(original[1]);
    await sut.moveHomeWidget(0, 1);

    await sut.restoreHomeWidget(removed);

    expect(await types(), [
      HomeWidgetType.whats_new,
      HomeWidgetType.artist_of_day,
      HomeWidgetType.album_of_day,
    ]);
    final restored = (await widgets())[1] as HomeArtistOfDayModel;
    expect(restored.shuffleMode, ShuffleMode.plus);
  });
}
